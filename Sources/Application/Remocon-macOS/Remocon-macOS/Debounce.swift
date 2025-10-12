// From my personal library

#if !os(Linux)
import Foundation
import Combine

/// Debounce a job.
///
/// 지정된 시간 공백이 생길때까지, 마지막 블록 실행을 제외하고 모두 취소.
///
/// ```swift
/// import GSTFoundation
/// var debouncedCopy: Int = 0
/// var myValue: Int = 0 {
///     didSet {
///         Debounce(for: .milliseconds(150)) {
///             debouncedCopy = myValue
///         }
///     }
/// }
/// ```
/// The closure passed as an argument is `@isolated(any)`.
///
/// 각 디바운스 블록은 컴파일 타임에 고유의 ID를 가짐. 함수로 오버랩 하고 다른 곳에서 호출해도 동일하게 식별됨.
///
/// 현재로선 생성된 인스턴스는 아무 쓸모 없음.
///
/// - Important: 첫번째 실행에 설정이 저장되며, 이후 programmatical하게 파라미터를 변경해도 반영 되지 않음.
/// - Important: 이 오브젝트의 실제 동작이 안전한 지 증명된 바가 없음. Actor-isolation에 의해 안전할 것으로 보임.
public struct Debounce: Sendable {
    private typealias ID = Int
    public typealias Publisher = PassthroughSubject<() -> Void, Never>
    public typealias Job = (publisher: Publisher, subscription: AnyCancellable)
    
    @MainActor
    private static var jobs: [ID: Job] = [:]
    
    /// Create a debounced task.
    ///
    /// - Parameters:
    ///     - interval: Interval time for throttle.
    ///     - scheduler: A scheduler for waiting the interval. `Runloop.main` is recommended.
    ///     - operation: A code block to run.
    ///     - fileID: The fild ID that is used to identify this block.
    ///     - line: The line number of this block that is used to identify this block.
    @discardableResult
    public init<S: Scheduler>(
        for interval: sending S.SchedulerTimeType.Stride,
        scheduler: sending S,
        operation: sending @isolated(any) @escaping () async -> Void,
        fileID: StaticString = #fileID,
        line: UInt = #line
    ) {
        var hasher = Hasher()
        hasher.combine(fileID.description)
        hasher.combine(line)
        let id = hasher.finalize()

        Task { @MainActor in
            let isolatedOperation: () -> Void = {
                Task { await operation() }
            }
            if let job = Self.jobs[id] {
                job.publisher.send(isolatedOperation)
            } else {
                let publisher = Publisher()
                let cancellable = publisher
                    .subscribe(on: DispatchQueue.global())
                    .debounce(for: interval, scheduler: scheduler)
                    .receive(on: RunLoop.main)
                    .sink(receiveValue: { $0() })
                Self.jobs[id] = (publisher, cancellable)
                // If not waiting, the first access will be ignored
                try? await Task.sleep(for: .milliseconds(20))
                publisher.send(isolatedOperation)
            }
        }
    }
    
    /// Create a throttled task.
    ///
    /// This is the convenient version of ``init(for:scheduler:operation:fileID:line:)``.
    ///
    /// The `scheduler` is fixed to `RunLoop.main`.
    ///
    /// - Parameters:
    ///     - interval: Interval time for throttle.
    ///     - operation: A code block to run.
    ///     - fileID: The fild ID that is used to identify this block.
    ///     - line: The line number of this block that is used to identify this block.
    @discardableResult
    public init(
        for interval: RunLoop.SchedulerTimeType.Stride,
        operation: sending @isolated(any) @escaping () async -> Void,
        fileID: StaticString = #fileID,
        line: UInt = #line
    ) {
        self.init(for: interval,
                  scheduler: RunLoop.main,
                  operation: operation,
                  fileID: fileID,
                  line: line)
    }
}
#endif
