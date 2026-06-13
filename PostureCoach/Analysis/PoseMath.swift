import CoreGraphics
import Foundation

enum PoseMath {
    static func angleDegrees(a: CGPoint, b: CGPoint, c: CGPoint) -> Double {
        let ab = CGVector(dx: a.x - b.x, dy: a.y - b.y)
        let cb = CGVector(dx: c.x - b.x, dy: c.y - b.y)
        let denominator = magnitude(ab) * magnitude(cb)
        guard denominator > .ulpOfOne else { return 0 }

        let rawCosine = dot(ab, cb) / denominator
        let cosine = clamp(Double(rawCosine), min: -1, max: 1)
        return acos(cosine) * 180 / .pi
    }

    static func midpoint(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    static func distance(_ a: CGPoint, _ b: CGPoint) -> Double {
        hypot(a.x - b.x, a.y - b.y)
    }

    static func vectorAngleToVertical(from start: CGPoint, to end: CGPoint) -> Double {
        let vector = CGVector(dx: end.x - start.x, dy: end.y - start.y)
        let verticalUp = CGVector(dx: 0, dy: -1)
        let denominator = magnitude(vector) * magnitude(verticalUp)
        guard denominator > .ulpOfOne else { return 0 }

        let cosine = clamp(Double(dot(vector, verticalUp) / denominator), min: -1, max: 1)
        return acos(cosine) * 180 / .pi
    }

    static func signedDistanceFromPointToLine(point: CGPoint, lineA: CGPoint, lineB: CGPoint) -> Double {
        let dx = lineB.x - lineA.x
        let dy = lineB.y - lineA.y
        let length = hypot(dx, dy)
        guard length > .ulpOfOne else { return distance(point, lineA) }

        let cross = dx * (point.y - lineA.y) - dy * (point.x - lineA.x)
        return cross / length
    }

    static func normalizedDistance(_ distance: Double, by referenceLength: Double) -> Double {
        guard abs(referenceLength) > .ulpOfOne else { return 0 }
        return distance / referenceLength
    }

    static func clamp<T: Comparable>(_ value: T, min lowerBound: T, max upperBound: T) -> T {
        Swift.max(lowerBound, Swift.min(value, upperBound))
    }

    private static func dot(_ a: CGVector, _ b: CGVector) -> CGFloat {
        a.dx * b.dx + a.dy * b.dy
    }

    private static func magnitude(_ vector: CGVector) -> CGFloat {
        hypot(vector.dx, vector.dy)
    }
}
