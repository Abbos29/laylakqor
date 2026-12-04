import Foundation
@testable import Laylakqor

/// A moment in the calendar the app's holidays go by.
func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0, _ second: Int = 0) -> Date {
    Calendar.seasons.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}
