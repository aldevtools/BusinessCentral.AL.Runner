Code map of the crate `al-bcdb`, one part of `docs/codemap.md`.
Line format and rules: the head of `docs/codemap.md`.

### al-bcdb

- `bacpac.rs`: `.bacpac` container (port of `Bacpac.cs`). Entry: `BacpacSource`.
- `bak.rs`: SQL Server backup path. Entry: `BakSource`.
- `bcp.rs`: Reads rows out of a bacpac's native-BCP data stream. Entry: `BacpacColumn`.
- `catalog.rs`: `to_index_bytes`/`from_index_bytes`. Entry: `PagePtr`.
- `error.rs`: Errors.
- `io.rs`: Byte source the readers work on. Entry: `ByteSource`.
- `lib.rs`: Reads Business Central data straight out of a SQL…
- `lob.rs`: Resolves off-row values. Entry: `LobReader`.
- `model.rs`: Reading `model.xml`. Entry: `ModelScan`.
- `mtf.rs`: Structural parser for the Microsoft Tape Format… Entry: `DataRegion`.
- `pagefile.rs`: `IndexStore`, `open_indexed`. Entry: `Page`.
- `query.rs`: `plan_read_table_in`. Entry: `BcTable`.
- `records.rs`: Record parsers (port of `Records.cs`). Entry: `record_type`.
- `scsu.rs`: Decoder for SCSU, Unicode Technical Standard #6. Entry: `decode`.
- `serve.rs`: Serve mode (port of `Program.Serve`).
- `source.rs`: Query surface both containers implement. Entry: `SourceTable`.
- `symbols.rs`: AL meaning layer (port of `Symbols.cs`). Entry: `AlField`.
- `types.rs`: Storage-form cells to typed values. Entry: `SysColumn`.
- `value.rs`: Decoded values.
- `zip.rs`: Zip central-directory reader over a [`ByteSource`]. Entry: `ZipEntry`.
