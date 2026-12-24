import XCTest
@testable import UNDISCOVERED

final class MetricFormatterTests: XCTestCase {
    func testDistance() {
        XCTAssertEqual(MetricFormatter.testMetric.distance(meters: 0), "0 km")
        XCTAssertEqual(MetricFormatter.testMetric.distance(meters: 1_550), "1.6 km")
        XCTAssertEqual(MetricFormatter.testImperial.distance(meters: 160_934.4), "100 mi")
    }

    func testArea() {
        XCTAssertEqual(MetricFormatter.testMetric.area(squareMeters: 1_250_000), "1.25 km²")
        XCTAssertEqual(MetricFormatter.testImperial.area(squareMeters: 2_589_988.110_336), "1 mi²")
    }

    func testSmallWorldPercentagesAreNotRoundedToZero() {
        let formatter = MetricFormatter.testMetric
        XCTAssertEqual(formatter.percent(fraction: 0), "0%")
        XCTAssertEqual(formatter.percent(fraction: 0.000_000_5), "0.00005%")
        XCTAssertEqual(formatter.percent(fraction: 0.000_000_000_1), "<0.000001%")
        XCTAssertEqual(formatter.percent(fraction: 0.125), "12.5%")
    }

    func testDuration() {
        XCTAssertEqual(MetricFormatter.testMetric.duration(-5), "0s")
        XCTAssertEqual(MetricFormatter.testMetric.duration(45), "45s")
        XCTAssertEqual(MetricFormatter.testMetric.duration(3_900), "1h 5m")
    }

    func testCountUsesGrouping() {
        XCTAssertEqual(MetricFormatter.testMetric.count(10_000), "10,000")
    }
}
