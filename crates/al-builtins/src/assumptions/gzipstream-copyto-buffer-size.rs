GZipStreamCopyToBufferSize => {
    id: "gzipstream-copyto-buffer-size",
    assumed: "DotNet System.IO.Compression.GZipStream.CopyTo(OutStream, BufferSize) of a decompressing stream with BufferSize 81920 or 4096 decodes and raises as CopyTo(OutStream) does, with a copy buffer of 131072 bytes for 81920 and 4096 bytes for 4096: the wrapped InStream is read that many bytes at a time, each Inflate call gets that much output space, and when one raises InvalidData its output is lost and the bytes of the calls before it stay in the OutStream (al-vm `dotnet/gzip_inflate.rs`). Measured on BC on Linux 27.5, 28.5 and 29.0 for members of a..z text of 100, 81920, 131073, 262144 and 1048576 bytes from GZipCompress and of 131073 bytes in 16384-byte stored blocks, with a CRC32 of 0, a valid trailer and no trailer, over an InStream at its start into an empty Temp Blob OutStream. Other buffer sizes refuse; a raise over an InStream that was read from or into an OutStream that holds bytes refuses.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 1888 (branch probe-gzip-bad-trailer), tests/al-language-onprem-dotnet/dotnet/dotnet/GZipDotNetBadTrailer.al: the copyto81920 and copyto4096 cells of every test (:176-177, expected values :192-326).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1888:"GZip DotNet Bad Trailer""#],
        since: "2026-12-03",
    },
}
