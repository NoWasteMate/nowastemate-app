//
//  ExpiryDateParser.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2026-11-15.
//

//  References:
//  NSRegularExpression: https://developer.apple.com/documentation/foundation/nsregularexpression
//  DateComponents.isValidDate: https://developer.apple.com/documentation/foundation/datecomponents/isvaliddate
// https://developer.apple.com/videos/play/wwdc2022/10025/
// https://inspection.canada.ca/en/food-labels/labelling/industry/date-markings-and-storage-instructions
// https://livehealthy.gov.nu.ca/en/node/623

import Foundation
import SwiftUI

struct ExpiryCandidate: Identifiable, Equatable {
    var id: Date { date }
    let date: Date
    let score: Int
}

enum ExpiryDateParser {

    // finding the patterns

    // 2026-11-15, 2026/11/15, 2026.11.15
    private static let isoRegex = #/\b(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})\b/#

    private static let monthCodes = ["JA", "FE", "MR", "AL", "MA", "JN", "JL", "AU", "SE", "OC", "NO", "DE"]
    
    // 2026 NO 15, 26 NO 15, NO 15 (year optional, Canadian YY MM DD order)
    // CFIA date markings: https://inspection.canada.ca/en/food-labels/labelling/industry/date-markings-and-storage-instructions
    private static let monthCodeRegex = #/\b(?:(\d{4}|\d{2})\s*)?(JA|FE|MR|AL|MA|JN|JL|AU|SE|OC|NO|DE)\s*(\d{1,2})\b/#
    
    // JUL 2027, JUL. 2027, JULY 2027 - last day of that month
    private static let monthYearRegex = #/\b(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)[A-Z]*\W*(\d{4})\b/#
    private static let monthNames = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"]
    
    // 15/11/2026, 11/15/26, 15.11.26
    private static let numericRegex = #/\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})\b/#

    private static let expiryKeywordRegex = #/\b(EXP|EXPIRY|EXPIRES|BB|BBE|BEST BEFORE|BEST BY|USE BY|MEILLEUR AVANT)\b/#
    private static let packagedOnRegex = #/\b(PACKAGED ON|PACKED ON|EMBALLE LE|EMPAQUETE LE|PKD|MFG|PROD|LOT)\b/#
    
    private enum Label { case expiry, packagedOn }
    
    private struct Match {
        let location: String.Index
        let date: Date
        let yearWasMissing: Bool
    }

    // seeing what is found and match each character
    // cleans the text, finds every date, and give each a score
    // +3 if best-before
    // -5 if packaged-on word
    // +1 if it's between today and 3 years
    // -2 if its more than a month past
    // thrown out so 0 or less if its more than 10 year away
    
    static func candidates(lines: [String], now: Date = .now, calendar: Calendar = .current) -> [ExpiryCandidate] {
        let normalized = lines.map(normalize)
        var found: [ExpiryCandidate] = []
        
        for (index, line) in normalized.enumerated() {
            let lineAbove = index > 0 ? normalized[index - 1] : ""
            let labelAbove = label(before: lineAbove.endIndex, in: lineAbove)
            
            for match in matches(in: line, now: now, calendar: calendar) {
                // the nearest label before the date on its own line, otherwise the line above
                let label = label(before: match.location, in: line) ?? labelAbove
                
                // "NO 15" with no year is only a date if a best-before keyword is right there
                if match.yearWasMissing && label != .expiry { continue }
                
                guard let range = rangeScore(match.date, now: now, calendar: calendar) else { continue }
                var score = range
                if label == .expiry { score += 3 }
                if label == .packagedOn { score -= 5 }
                
                found.append(ExpiryCandidate(date: match.date, score: score))
            }
        }
        
        let unique = Dictionary(grouping: found, by: \.date).compactMap { $0.value.max(by: { $0.score < $1.score }) }
        return unique
            .filter { $0.score > 0 }
            // tie-break by date so the top result doesn't flip between updates
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.date < $1.date }
    }

    // cleaning up the characters by upper casing them

    private static func normalize(_ raw: String) -> String {
        raw.folding(options: .diacriticInsensitive, locale: nil)
            .uppercased()
            .replacing(#/\b(BB|MA)\s*\/\s*(BB|MA)\b/#, with: "BB")
            .split(separator: " ", omittingEmptySubsequences: false)
            .map(fixOCRDigits)
            .joined(separator: " ")
    }
    
    // "2O26-11-1S" -> "2026-11-15". Only in tokens that are mostly digits, and only for letters
        // next to a digit, so "NO" (November) and "BB:" stay letters
    private static func fixOCRDigits(_ token: Substring) -> String {
        let alphanumerics = token.filter { $0.isLetter || $0.isNumber }
        let digitCount = alphanumerics.filter(\.isNumber).count
        guard digitCount > 0, digitCount * 2 >= alphanumerics.count else { return String(token) }
        
        let swaps: [Character: Character] = ["O": "0", "I": "1", "L": "1", "S": "5", "B": "8"]
        let chars = Array(token)
        var fixed = ""
        for (i, char) in chars.enumerated() {
            let nextToDigit = (i > 0 && chars[i - 1].isNumber) || (i + 1 < chars.count && chars[i + 1].isNumber)
            let afterLetter = i > 0 && chars[i - 1].isLetter
            if let swap = swaps[char], nextToDigit, !afterLetter {
                fixed.append(swap)
            } else {
                fixed.append(char)
            }
        }
        return fixed
    }
    

    // Matching the result for the user by score
    

    private static func matches(in line: String, now: Date, calendar: Calendar) -> [Match] {
        var result: [Match] = []

        for m in line.matches(of: isoRegex) {
            guard let y = Int(m.1), let mo = Int(m.2), let d = Int(m.3),
                  let date = makeDate(year: y, month: mo, day: d, calendar: calendar) else { continue }
            
            result.append(Match(location: m.range.lowerBound, date: date, yearWasMissing: false))
        }
        
        for m in line.matches(of: monthCodeRegex) {
            guard let monthIndex = monthCodes.firstIndex(of: String(m.2)),
                  let day = Int(m.3) else { continue }
            
            let year = m.1.flatMap { Int($0) }
            
            let date = year.map { makeDate(year: fullYear($0), month: monthIndex + 1, day: day, calendar: calendar) }
            ?? nextOccurrence(month: monthIndex + 1, day: day, now: now, calendar: calendar)
            
            guard let date else { continue }
            result.append(Match(location: m.range.lowerBound, date: date, yearWasMissing: year == nil))
        }
        
        for m in line.matches(of: monthYearRegex) {
            guard let month = monthNames.firstIndex(of: String(m.1)), let year = Int(m.2),
                  let first = makeDate(year: year, month: month + 1, day: 1, calendar: calendar),
                  let days = calendar.range(of: .day, in: .month, for: first)?.count,
                  let date = makeDate(year: year, month: month + 1, day: days, calendar: calendar) else { continue }
            result.append(Match(location: m.range.lowerBound, date: date, yearWasMissing: false))
        }
        
        for m in line.matches(of: numericRegex) {
            guard let a = Int(m.1), let b = Int(m.2), let y = Int(m.3) else { continue }
            // both numbers <= 12 (and different) means it could be read either way, so return both
            let readings: [(day: Int, month: Int)]
            if a <= 12 && b <= 12 && a != b {
                readings = [(a, b), (b, a)]
            } else if a > 12 {
                // 15/11/2026: day first
                readings = [(a, b)]
            } else {
                // 11/15/26: month first
                readings = [(b, a)]
            }
            for reading in readings {
                guard let date = makeDate(year: fullYear(y), month: reading.month, day: reading.day, calendar: calendar) else { continue }
                result.append(Match(location: m.range.lowerBound, date: date, yearWasMissing: false))
            }
        }

        return result
    }

    // Labels section

    // the closest keyword before `location`; Int.max means "the last one on the line"
    private static func label(before location: String.Index, in line: String) -> Label? {
        let labels = line.matches(of: expiryKeywordRegex).map { ($0.range.lowerBound, Label.expiry) }
        + line.matches(of: packagedOnRegex).map { ($0.range.lowerBound, Label.packagedOn) }
        return labels.filter { $0.0 < location }.max(by: { $0.0 < $1.0 })?.1
    }
    
    // nil = drop it (more than 10 years away, probably a lot number); +1 if between today and 3 years
    private static func rangeScore(_ date: Date, now: Date, calendar: Calendar) -> Int? {
        guard let tooFar = calendar.date(byAdding: .year, value: 10, to: now),
              let tooOld = calendar.date(byAdding: .year, value: -10, to: now),
              date < tooFar, date > tooOld else { return nil }
        
        let today = calendar.startOfDay(for: now)
        let limit = calendar.date(byAdding: .year, value: 3, to: today) ?? today
        return date >= today && date <= limit ? 1 : 0
    }
    
    // Dates section
    private static func makeDate(year: Int, month: Int, day: Int, calendar: Calendar) -> Date? {
        let components = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: year, month: month, day: day, hour: 23, minute: 59, second: 59)
        guard components.isValidDate else { return nil }
        return components.date
    }
    
    // "NO 15" with no year means the next 15 Nov, today included (up to 4 years ahead, for 29 Feb)
    private static func nextOccurrence(month: Int, day: Int, now: Date, calendar: Calendar) -> Date? {
        let thisYear = calendar.component(.year, from: now)
        let today = calendar.startOfDay(for: now)
        for year in thisYear...(thisYear + 4) {
            if let date = makeDate(year: year, month: month, day: day, calendar: calendar), date >= today {
                return date
            }
        }
        return nil
    }

    private static func fullYear(_ year: Int) -> Int { year < 100 ? 2000 + year : year }

}

#if DEBUG

#Preview("Parser checks") {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 12))!
    let cases: [[String]] = [
        ["BEST BEFORE", "2026 NO 15"],
        ["MEILLEUR AVANT / BEST BEFORE 26 NO 15"],
        ["BEST BEFORE NO 15"],
        ["BEST BEFORE", "NO 05"],
        ["NO 15"],
        ["NO SUGAR ADDED", "MA 12"],
        ["PACKAGED ON 26 NO 01", "BEST BEFORE 26 NO 20"],
        ["EXP 15/11/2026"],
        ["EXP 03/04/27"],
        ["LOT 2611151234"],
        ["Nutrition Facts", "Calories 120"],
        ["EXP 27 FE 31"],
        ["BB 2O26-11-1S"],
        ["BB:2026-11-15"],
        ["JUL . 2027"],
        ["BEST BEFORE", "JULY 2027"],
        ["BB/MA 26 NO 15"],
        ["BEST BEFORE 26NO15"],
        ["EMPAQUETÉ LE 26 NO 01"],
        ["MAY CONTAIN 2027"],
    ]
    return List(cases, id: \.self) { lines in
        let found = ExpiryDateParser.candidates(lines: lines, now: now)
        VStack(alignment: .leading) {
            Text(lines.joined(separator: " | ")).font(.caption.monospaced())
            Text(found.isEmpty ? "nothing"
                 : found.map { "\($0.date.formatted(date: .abbreviated, time: .omitted)) (\($0.score))" }
                        .joined(separator: ", "))
        }
    }
}
#endif
