import Foundation

actor AIService {
    static let shared = AIService()

    private var apiKey: String?
    private let baseURL = "https://api.anthropic.com/v1/messages"
    private let model = "claude-sonnet-4-20250514"

    func configure(apiKey: String) {
        self.apiKey = apiKey
    }

    // MARK: - Generate Date Plan from Ideas

    func generateDatePlan(
        ideas: [DateIdea],
        userInterests: [Interest],
        partnerInterests: [Interest],
        availableDates: [Date],
        userName: String,
        partnerName: String
    ) async throws -> GeneratedPlan {
        let prompt = buildPlanPrompt(
            ideas: ideas,
            userInterests: userInterests,
            partnerInterests: partnerInterests,
            availableDates: availableDates,
            userName: userName,
            partnerName: partnerName
        )

        let response = try await sendMessage(prompt)
        return try parsePlanResponse(response)
    }

    // MARK: - Analyze Interests from Ideas

    func analyzeInterests(from ideas: [DateIdea]) async throws -> [SuggestedInterest] {
        let ideaSummaries = ideas.map { "\($0.title) (\($0.category.rawValue)): \($0.descriptionText)" }
        let prompt = """
        Analyze these date ideas and extract the key interests and preferences they reveal about the person who suggested them. \
        Return a JSON array of objects with "name" (interest name), "category" (one of: \(InterestCategory.allCases.map(\.rawValue).joined(separator: ", "))), and "strength" (0.0 to 1.0 indicating how strongly this interest comes through).

        Date ideas:
        \(ideaSummaries.joined(separator: "\n"))

        Return ONLY valid JSON array, no other text.
        """

        let response = try await sendMessage(prompt)
        return try parseInterestsResponse(response)
    }

    // MARK: - Generate Idea Suggestions

    func suggestIdeas(
        userInterests: [Interest],
        partnerInterests: [Interest],
        existingIdeas: [DateIdea],
        userName: String,
        partnerName: String
    ) async throws -> [IdeaSuggestion] {
        let userInterestNames = userInterests.map(\.name).joined(separator: ", ")
        let partnerInterestNames = partnerInterests.map(\.name).joined(separator: ", ")
        let existingTitles = existingIdeas.map(\.title).joined(separator: ", ")

        let prompt = """
        You are a romantic date planning assistant. Based on two partners' interests, suggest 5 creative and thoughtful date ideas.

        \(userName)'s interests: \(userInterestNames.isEmpty ? "Not specified yet" : userInterestNames)
        \(partnerName)'s interests: \(partnerInterestNames.isEmpty ? "Not specified yet" : partnerInterestNames)
        Existing ideas to avoid repeating: \(existingTitles.isEmpty ? "None yet" : existingTitles)

        For each suggestion, return a JSON array of objects with:
        - "title": catchy name for the date
        - "description": 2-3 sentence description of the date idea
        - "category": one of [\(InterestCategory.allCases.map { "\"\($0.rawValue)\"" }.joined(separator: ", "))]
        - "whyItWorks": brief explanation of why this matches both partners' interests
        - "estimatedCost": one of ["Free", "$", "$$", "$$$", "$$$$"]
        - "tags": array of 2-4 relevant tags
        - "preferredTime": one of ["Morning", "Afternoon", "Evening", "Late Night", "Weekend", "Any Time"]

        Be creative, specific, and considerate. Think about how to combine both partners' interests in novel ways.
        Return ONLY valid JSON array, no other text.
        """

        let response = try await sendMessage(prompt)
        return try parseIdeaSuggestionsResponse(response)
    }

    // MARK: - Enhance an Idea into a Full Plan

    func enhanceIdeaToPlan(
        idea: DateIdea,
        partnerInterests: [Interest],
        availableDate: Date?
    ) async throws -> GeneratedPlan {
        let dateStr = availableDate.map { formatDate($0) } ?? "flexible"
        let interests = partnerInterests.map(\.name).joined(separator: ", ")

        let prompt = """
        Turn this date idea into a detailed, step-by-step plan that someone could follow to execute a wonderful date.

        Idea: \(idea.title)
        Description: \(idea.descriptionText)
        Category: \(idea.category.rawValue)
        Location hint: \(idea.locationName ?? "Not specified")
        Budget: \(idea.estimatedCost.displayName)
        Preferred time: \(idea.preferredTime.rawValue)
        Target date: \(dateStr)
        Partner's interests to weave in: \(interests.isEmpty ? "surprise them!" : interests)

        Return a JSON object with:
        - "title": refined plan title
        - "description": overview paragraph
        - "reasoning": why this plan will resonate (mention partner interests)
        - "steps": array of objects with "order" (int), "title", "detail" (actionable instruction), "time" (suggested time like "6:00 PM"), "location" (if applicable)
        - "estimatedDuration": total minutes
        - "estimatedCost": one of ["Free", "$", "$$", "$$$", "$$$$"]
        - "proTips": array of 2-3 extra tips to make it special

        Be specific and actionable. Include things like what to wear, what to order, conversation starters, etc.
        Return ONLY valid JSON, no other text.
        """

        let response = try await sendMessage(prompt)
        return try parsePlanResponse(response)
    }

    // MARK: - Private Helpers

    private func sendMessage(_ userMessage: String) async throws -> String {
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            return try generateFallbackResponse(for: userMessage)
        }

        guard let url = URL(string: baseURL) else {
            throw AIServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 2048,
            "system": """
                You are a romantic date planning assistant embedded in an iOS app called Manception. \
                You help couples plan amazing dates by combining their interests creatively. \
                Always return responses in the exact JSON format requested. \
                Be warm, specific, and thoughtful in your suggestions.
                """,
            "messages": [
                ["role": "user", "content": userMessage]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw AIServiceError.apiError(statusCode: statusCode)
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let content = json?["content"] as? [[String: Any]],
              let firstBlock = content.first,
              let text = firstBlock["text"] as? String else {
            throw AIServiceError.invalidResponse
        }

        return text
    }

    private func generateFallbackResponse(for prompt: String) throws -> String {
        // Provide rich built-in suggestions when no API key is configured
        if prompt.contains("suggest") || prompt.contains("creative") {
            return Self.fallbackIdeaSuggestions
        } else if prompt.contains("step-by-step") || prompt.contains("Turn this date idea") {
            return Self.fallbackPlanResponse
        } else if prompt.contains("Analyze these date ideas") {
            return Self.fallbackInterestAnalysis
        } else {
            return Self.fallbackPlanFromIdeas
        }
    }

    private func buildPlanPrompt(
        ideas: [DateIdea],
        userInterests: [Interest],
        partnerInterests: [Interest],
        availableDates: [Date],
        userName: String,
        partnerName: String
    ) -> String {
        let ideaList = ideas.map { "- \($0.title) (\($0.category.rawValue)): \($0.descriptionText)" }.joined(separator: "\n")
        let userInt = userInterests.map(\.name).joined(separator: ", ")
        let partnerInt = partnerInterests.map(\.name).joined(separator: ", ")
        let dates = availableDates.map { formatDate($0) }.joined(separator: ", ")

        return """
        Create a detailed date plan combining these elements for \(userName) and \(partnerName):

        Shared date ideas:
        \(ideaList)

        \(userName)'s interests: \(userInt.isEmpty ? "Still learning" : userInt)
        \(partnerName)'s interests: \(partnerInt.isEmpty ? "Still learning" : partnerInt)
        Available dates: \(dates.isEmpty ? "Flexible" : dates)

        Return a JSON object with:
        - "title": creative plan name
        - "description": 2-3 sentence overview
        - "reasoning": why this plan works for both partners (reference their specific interests)
        - "steps": array of objects with "order", "title", "detail", "time", "location"
        - "estimatedDuration": total minutes
        - "estimatedCost": one of ["Free", "$", "$$", "$$$", "$$$$"]
        - "proTips": array of 2-3 tips

        Return ONLY valid JSON, no other text.
        """
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    private func parsePlanResponse(_ response: String) throws -> GeneratedPlan {
        let cleaned = response
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleaned.data(using: .utf8) else {
            throw AIServiceError.parseError
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let json = json else {
            throw AIServiceError.parseError
        }

        let steps: [PlanStep] = (json["steps"] as? [[String: Any]] ?? []).enumerated().map { index, stepDict in
            PlanStep(
                order: stepDict["order"] as? Int ?? index + 1,
                title: stepDict["title"] as? String ?? "Step \(index + 1)",
                detail: stepDict["detail"] as? String ?? "",
                time: stepDict["time"] as? String,
                location: stepDict["location"] as? String
            )
        }

        let costStr = json["estimatedCost"] as? String ?? "$$"
        let cost = CostRange.allCases.first { $0.rawValue == costStr } ?? .moderate

        return GeneratedPlan(
            title: json["title"] as? String ?? "Date Plan",
            description: json["description"] as? String ?? "",
            reasoning: json["reasoning"] as? String ?? "",
            steps: steps,
            estimatedDuration: TimeInterval((json["estimatedDuration"] as? Int ?? 120) * 60),
            estimatedCost: cost,
            proTips: json["proTips"] as? [String] ?? []
        )
    }

    private func parseInterestsResponse(_ response: String) throws -> [SuggestedInterest] {
        let cleaned = response
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleaned.data(using: .utf8) else {
            throw AIServiceError.parseError
        }

        let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        guard let array = array else {
            throw AIServiceError.parseError
        }

        return array.compactMap { dict in
            guard let name = dict["name"] as? String,
                  let categoryStr = dict["category"] as? String,
                  let category = InterestCategory.allCases.first(where: { $0.rawValue == categoryStr }),
                  let strength = dict["strength"] as? Double else {
                return nil
            }
            return SuggestedInterest(name: name, category: category, strength: strength)
        }
    }

    private func parseIdeaSuggestionsResponse(_ response: String) throws -> [IdeaSuggestion] {
        let cleaned = response
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleaned.data(using: .utf8) else {
            throw AIServiceError.parseError
        }

        let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        guard let array = array else {
            throw AIServiceError.parseError
        }

        return array.compactMap { dict in
            guard let title = dict["title"] as? String,
                  let description = dict["description"] as? String,
                  let categoryStr = dict["category"] as? String else {
                return nil
            }
            let category = InterestCategory.allCases.first { $0.rawValue == categoryStr } ?? .entertainment
            let costStr = dict["estimatedCost"] as? String ?? "$$"
            let cost = CostRange.allCases.first { $0.rawValue == costStr } ?? .moderate
            let timeStr = dict["preferredTime"] as? String ?? "Evening"
            let time = PreferredTime.allCases.first { $0.rawValue == timeStr } ?? .evening

            return IdeaSuggestion(
                title: title,
                description: description,
                category: category,
                whyItWorks: dict["whyItWorks"] as? String ?? "",
                estimatedCost: cost,
                tags: dict["tags"] as? [String] ?? [],
                preferredTime: time
            )
        }
    }

    // MARK: - Fallback Responses (when no API key)

    private static let fallbackIdeaSuggestions = """
    [
      {
        "title": "Sunset Picnic at the Park",
        "description": "Pack a basket with your favorite cheeses, fruits, and a bottle of wine. Find a scenic hilltop spot and watch the sunset together while sharing stories about your favorite memories.",
        "category": "Outdoors & Nature",
        "whyItWorks": "Combines a love of food with the beauty of nature for a relaxed, intimate experience",
        "estimatedCost": "$",
        "tags": ["romantic", "outdoors", "food", "sunset"],
        "preferredTime": "Evening"
      },
      {
        "title": "Mystery Dessert Tour",
        "description": "Visit 3-4 dessert spots in your city, splitting one item at each place. Rate each stop and crown a winner at the end. Bonus: take photos of every treat.",
        "category": "Food & Dining",
        "whyItWorks": "Perfect for food lovers who enjoy exploring new places together",
        "estimatedCost": "$$",
        "tags": ["foodie", "adventure", "dessert", "walking"],
        "preferredTime": "Afternoon"
      },
      {
        "title": "Pottery Class for Two",
        "description": "Book a couples pottery class and make matching mugs or bowls. It's messy, hilarious, and you'll have a keepsake to remember the date by.",
        "category": "Arts & Culture",
        "whyItWorks": "A creative, hands-on activity that sparks laughter and collaboration",
        "estimatedCost": "$$",
        "tags": ["creative", "hands-on", "memorable", "class"],
        "preferredTime": "Weekend"
      },
      {
        "title": "Stargazing & Hot Chocolate",
        "description": "Drive to a spot away from city lights, bring blankets and a thermos of hot chocolate. Use a stargazing app to identify constellations together.",
        "category": "Outdoors & Nature",
        "whyItWorks": "An intimate, low-key experience perfect for deep conversations under the stars",
        "estimatedCost": "Free",
        "tags": ["romantic", "nature", "intimate", "nighttime"],
        "preferredTime": "Late Night"
      },
      {
        "title": "Cook-Off Challenge",
        "description": "Each person picks a secret ingredient, then you both have 45 minutes to create a dish using it. Judge each other's creations and the loser does dishes!",
        "category": "Cozy Night In",
        "whyItWorks": "Playful competition at home that builds teamwork and results in a delicious meal",
        "estimatedCost": "$",
        "tags": ["cooking", "competitive", "fun", "home"],
        "preferredTime": "Evening"
      }
    ]
    """

    private static let fallbackPlanResponse = """
    {
      "title": "The Perfect Evening Out",
      "description": "A thoughtfully curated evening that starts with a scenic walk, flows into a memorable dinner experience, and ends with a sweet surprise. Every detail is designed to show your partner how much you pay attention to what they love.",
      "reasoning": "This plan weaves together shared interests in food, ambiance, and quality time. The progression from active to intimate creates a natural arc that deepens connection throughout the evening.",
      "steps": [
        {
          "order": 1,
          "title": "Set the Scene",
          "detail": "Text your partner a hint about the evening: 'Wear something you feel great in tonight.' This builds anticipation and shows thoughtfulness. Prepare a small handwritten note or pick up a single flower to give when you meet.",
          "time": "5:30 PM",
          "location": "Home"
        },
        {
          "order": 2,
          "title": "Scenic Warm-Up Walk",
          "detail": "Start with a 20-minute stroll through a nearby park or scenic area. Use this time to disconnect from the day. Ask open-ended questions like 'What was the best part of your week?'",
          "time": "6:00 PM",
          "location": "Local park or waterfront"
        },
        {
          "order": 3,
          "title": "Dinner with Intention",
          "detail": "Arrive at the restaurant you've already researched. If your partner loves trying new things, suggest sharing multiple small plates. Order something you've never tried before together.",
          "time": "6:45 PM",
          "location": "Restaurant"
        },
        {
          "order": 4,
          "title": "The Sweet Finish",
          "detail": "Instead of dessert at the restaurant, walk to a nearby dessert shop or ice cream spot. The change of scenery keeps the energy flowing. Share one item you both pick together.",
          "time": "8:15 PM",
          "location": "Dessert spot nearby"
        },
        {
          "order": 5,
          "title": "Reflection Moment",
          "detail": "On the walk back, share your favorite moment from the evening. End by making plans for the next date - this creates something to look forward to together.",
          "time": "9:00 PM",
          "location": "Walking home"
        }
      ],
      "estimatedDuration": 210,
      "estimatedCost": "$$",
      "proTips": [
        "Make a reservation ahead of time - nothing kills romance like a 45-minute wait",
        "Put your phone on Do Not Disturb for the entire evening",
        "If your partner mentions something they enjoy during the date, make a mental note for next time"
      ]
    }
    """

    private static let fallbackInterestAnalysis = """
    [
      {"name": "Trying new restaurants", "category": "Food & Dining", "strength": 0.9},
      {"name": "Outdoor activities", "category": "Outdoors & Nature", "strength": 0.7},
      {"name": "Creative experiences", "category": "Arts & Culture", "strength": 0.6},
      {"name": "Cozy evenings", "category": "Cozy Night In", "strength": 0.8}
    ]
    """

    private static let fallbackPlanFromIdeas = """
    {
      "title": "A Date Built for Two",
      "description": "This plan combines elements from your shared ideas into a cohesive, flowing experience that highlights what you both enjoy most.",
      "reasoning": "By weaving together different interests, this date feels personal and shows real thought went into the planning.",
      "steps": [
        {
          "order": 1,
          "title": "The Thoughtful Start",
          "detail": "Begin the date with a small surprise that shows you've been paying attention. Pick up their favorite coffee or a small treat before you meet up.",
          "time": "Start time",
          "location": "Meeting spot"
        },
        {
          "order": 2,
          "title": "The Main Experience",
          "detail": "Head to the main activity you've planned. Be present, ask questions, and genuinely engage with the experience together.",
          "time": "+30 min",
          "location": "Activity location"
        },
        {
          "order": 3,
          "title": "Dinner & Connection",
          "detail": "Find a spot nearby for dinner. Share plates if possible - it creates natural moments of connection and conversation.",
          "time": "+2 hours",
          "location": "Restaurant"
        },
        {
          "order": 4,
          "title": "The Unexpected Finish",
          "detail": "End with something unexpected - a moonlit walk, a visit to a lookout point, or a stop at a late-night bookshop. The surprise element makes it memorable.",
          "time": "+3 hours",
          "location": "Surprise spot"
        }
      ],
      "estimatedDuration": 180,
      "estimatedCost": "$$",
      "proTips": [
        "The best dates feel effortless because of preparation behind the scenes",
        "Follow up the next day with a message about your favorite moment"
      ]
    }
    """
}

// MARK: - Response Types

struct GeneratedPlan {
    let title: String
    let description: String
    let reasoning: String
    let steps: [PlanStep]
    let estimatedDuration: TimeInterval
    let estimatedCost: CostRange
    let proTips: [String]
}

struct SuggestedInterest {
    let name: String
    let category: InterestCategory
    let strength: Double
}

struct IdeaSuggestion: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let category: InterestCategory
    let whyItWorks: String
    let estimatedCost: CostRange
    let tags: [String]
    let preferredTime: PreferredTime
}

// MARK: - Errors

enum AIServiceError: LocalizedError {
    case noAPIKey
    case invalidURL
    case apiError(statusCode: Int)
    case invalidResponse
    case parseError

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "No API key configured. Add your Claude API key in Settings."
        case .invalidURL:
            return "Invalid API URL."
        case .apiError(let code):
            return "API error (status \(code)). Please check your API key."
        case .invalidResponse:
            return "Received an unexpected response from the AI."
        case .parseError:
            return "Could not understand the AI's response. Please try again."
        }
    }
}
