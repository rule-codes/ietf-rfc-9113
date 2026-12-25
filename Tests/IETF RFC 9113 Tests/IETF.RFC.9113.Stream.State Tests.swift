import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Stream.State Tests` {

    typealias Row = (HTTP2.Stream.State, HTTP2.Stream.Action, HTTP2.Stream.State?)

    static let sending: [Row] = [
        (.idle, .headers(.open), .open),
        (.idle, .headers(.ended), .halfClosedLocal),
        (.idle, .promise, .reservedLocal),
        (.idle, .data(.open), nil),
        (.idle, .reset, nil),
        (.idle, .window, nil),
        (.reservedLocal, .headers(.open), .halfClosedRemote),
        (.reservedLocal, .headers(.ended), .closed),
        (.reservedLocal, .data(.open), nil),
        (.reservedLocal, .window, nil),
        (.reservedLocal, .reset, .closed),
        (.reservedRemote, .headers(.open), nil),
        (.reservedRemote, .window, .reservedRemote),
        (.reservedRemote, .reset, .closed),
        (.open, .data(.open), .open),
        (.open, .data(.ended), .halfClosedLocal),
        (.open, .headers(.ended), .halfClosedLocal),
        (.open, .reset, .closed),
        (.halfClosedLocal, .headers(.open), nil),
        (.halfClosedLocal, .data(.open), nil),
        (.halfClosedLocal, .window, .halfClosedLocal),
        (.halfClosedLocal, .reset, .closed),
        (.halfClosedRemote, .data(.open), .halfClosedRemote),
        (.halfClosedRemote, .data(.ended), .closed),
        (.halfClosedRemote, .headers(.ended), .closed),
        (.closed, .headers(.open), nil),
        (.closed, .data(.open), nil),
        (.closed, .reset, nil),
        (.closed, .window, nil),
    ]

    static let receiving: [Row] = [
        (.idle, .headers(.ended), .halfClosedRemote),
        (.idle, .promise, .reservedRemote),
        (.reservedRemote, .headers(.open), .halfClosedLocal),
        (.reservedRemote, .window, nil),
        (.reservedLocal, .headers(.open), nil),
        (.reservedLocal, .window, .reservedLocal),
        (.open, .data(.ended), .halfClosedRemote),
        (.halfClosedLocal, .data(.ended), .closed),
        (.halfClosedRemote, .data(.open), nil),
        (.halfClosedRemote, .window, .halfClosedRemote),
    ]

    @Test(arguments: sending)
    func `sending moves a stream as section 5.1 draws it`(row: Row) {
        #expect(row.0.sending(row.1) == row.2)
    }

    @Test(arguments: receiving)
    func `receiving moves a stream as section 5.1 draws it`(row: Row) {
        #expect(row.0.receiving(row.1) == row.2)
    }
}
