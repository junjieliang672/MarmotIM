import XCTest
@testable import MarmotIM

/// A number pad digit while composing goes into the buffer, and the candidates
/// offer every reading of it: 第3 for `di3`, iPhone 16 for `iphone16`, abc123.
final class DigitInputTests: XCTestCase {

    private func candidate(_ text: String, id: UInt32, type: InputCodeType = .pinyin,
                           full: Bool = true) -> Candidate {
        Candidate(entryId: id, text: text, code: "code", codeType: type, isFullMatch: full,
                  wubiBaseFrequency: 0, pinyinBaseFrequency: 0, score: 0)
    }

    func testOnlyTheNumberPadCounts() {
        for keyCode: UInt16 in [82, 83, 84, 85, 86, 87, 88, 89, 91, 92] {
            XCTAssertTrue(DigitInput.isKeypadDigit(keyCode: keyCode), "keypad \(keyCode)")
        }
        // The digit row 1…0, and the keypad's . + - Enter
        for keyCode: UInt16 in [18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 65, 69, 78, 76] {
            XCTAssertFalse(DigitInput.isKeypadDigit(keyCode: keyCode), "key \(keyCode)")
        }
    }

    func testSplitTakesTheTrailingDigits() {
        XCTAssertEqual(DigitInput.split("di3")?.letters, "di")
        XCTAssertEqual(DigitInput.split("di3")?.digits, "3")
        XCTAssertEqual(DigitInput.split("iphone16")?.letters, "iphone")
        XCTAssertEqual(DigitInput.split("iphone16")?.digits, "16")
        XCTAssertNil(DigitInput.split("di"), "no digits")
        XCTAssertNil(DigitInput.split("123"), "nothing before the digits")
        XCTAssertEqual(DigitInput.split("h5a2")?.letters, "h5a", "only the digits at the end")
    }

    func testLettersCandidatesTakeTheDigitsInTheirOrder() {
        let stem = [candidate("第", id: 1), candidate("地", id: 2), candidate("低", id: 3)]
        let result = DigitInput.candidates(whole: [], stem: (stem, "3"), typed: "di3", pageSize: 5)
        XCTAssertEqual(result.map(\.text), ["第3", "地3", "低3", "di3"])
        XCTAssertEqual(result[0].entryId, 1, "choosing 第3 is choosing 第 for di")
        XCTAssertFalse(result[0].isTypedText)
    }

    func testWholeMatchComesFirst() {
        let whole = [candidate("iPhone 16", id: 9, type: .english)]
        let stem = [candidate("iphone", id: 8, type: .english)]
        let result = DigitInput.candidates(whole: whole, stem: (stem, "16"), typed: "iphone16", pageSize: 5)
        XCTAssertEqual(result.map(\.text), ["iPhone 16", "iphone16"])
        XCTAssertEqual(result[1].entryId, 8, "iphone + 16 equals the typed text, which is not listed twice")
        XCTAssertFalse(result[1].isTypedText)
    }

    func testEnglishCompletionsOfTheLettersAreLeftOut() {
        let stem = [candidate("iphone", id: 1, type: .english),
                    candidate("iphones", id: 2, type: .english, full: false)]
        let result = DigitInput.candidates(whole: [], stem: (stem, "16"), typed: "Iphone16", pageSize: 5)
        XCTAssertEqual(result.map(\.text), ["iphone16", "Iphone16"])
    }

    func testTypedTextIsOnTheFirstPage() {
        let stem = (1...12).map { candidate("字\($0)", id: UInt32($0)) }
        let result = DigitInput.candidates(whole: [], stem: (stem, "123"), typed: "abc123", pageSize: 5)
        XCTAssertEqual(result[4].text, "abc123", "the first page's last slot")
        XCTAssertTrue(result[4].isTypedText)
        XCTAssertEqual(result.count, 13)
    }

    func testDigitsInsideTheBufferStillOfferTheTypedText() {
        let result = DigitInput.candidates(whole: [], stem: nil, typed: "di3g", pageSize: 5)
        XCTAssertEqual(result.map(\.text), ["di3g"],
                       "with nothing to match, space still commits what was typed")
    }
}
