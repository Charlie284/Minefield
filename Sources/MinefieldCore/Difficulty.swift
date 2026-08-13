import Foundation

public enum Difficulty: String, CaseIterable, Identifiable, Sendable {
  case beginner
  case intermediate
  case expert

  public var id: Self { self }

  public var title: String {
    switch self {
    case .beginner: "Beginner"
    case .intermediate: "Intermediate"
    case .expert: "Expert"
    }
  }

  public var width: Int {
    switch self {
    case .beginner: 9
    case .intermediate: 16
    case .expert: 30
    }
  }

  public var height: Int {
    switch self {
    case .beginner: 9
    case .intermediate, .expert: 16
    }
  }

  public var mineCount: Int {
    switch self {
    case .beginner: 10
    case .intermediate: 40
    case .expert: 99
    }
  }
}
