import NIO

/**
 Keeps the first error reported on the channel once the TLS handler is in.

 After `STARTTLS` the client sends its next `EHLO` without waiting for the
 handshake to finish. When the handshake fails, NIOSSL reports the cause on the
 pipeline's error path and then closes the channel, so the `EHLO` only sees the
 closed channel. Installed right after the TLS handler, this handler keeps that
 cause so a failed upgrade can report it; it is read only then. It adds no wait
 and changes no order: the upgrade runs exactly as before, and this handler
 passes everything on.
 */
final class TLSHandshakeErrorRecorder: ChannelInboundHandler, @unchecked Sendable {
    typealias InboundIn = ByteBuffer

    private let eventLoop: EventLoop

    // Read and written on `eventLoop` only.
    private var firstError: Error?

    init(eventLoop: EventLoop) {
        self.eventLoop = eventLoop
    }

    func errorCaught(context: ChannelHandlerContext, error: Error) {
        if firstError == nil {
            firstError = error
        }
        context.fireErrorCaught(error)
    }

    /// The first error reported since the TLS handler was installed, if any.
    func recordedError() async -> Error? {
        try? await eventLoop.submit { self.firstError }.get()
    }
}
