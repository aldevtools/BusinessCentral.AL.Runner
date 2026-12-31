// The 44 cells of corpus PR 2447 (XmlWriteToDeclaredEncodings.al, codeunit 69660), one test per cell, so that each one is
// compared on its own. Generated from that file; the values are BC's.
// Tests that main serves come first: after a refused one main flags the rest of the codeunit.
codeunit 79601 "WDE Cells"
{
    Subtype = Test;

    var
        Cell: Codeunit "WDE Cell";

    [Test]
    procedure P_utf8_upper()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="UTF-8"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="UTF-8"?>\r\n<r />', 48, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D225554462D38223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_declaration_without_encoding()
    begin
        Cell.Parsed('<?xml version="1.0"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 48, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_utf16_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure P_utf8_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-8"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-8"?>\r\n<r><U+00E4><U+20AC></r>', 55, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C723EC3A4E282AC3C2F723E', 'ok');
    end;

    [Test]
    procedure P_utf16_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r><U+00E4><U+20AC></r>', 102, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A003C0072003E00E400AC203C002F0072003E00', 'error');
    end;

    [Test]
    procedure L_utf8_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-8"?>' + Cell.LF() + '<r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-8"?>\r\n\r\n<r />', 50, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure RT_utf8_parsed()
    begin
        Cell.RoundTrip('<?xml version="1.0" encoding="utf-8"?><r/>', '<?xml version="1.0" encoding="utf-8"?>\r\n<r />');
        Cell.Check('<?xml version="1.0" encoding="utf-8"?>\r\n\r\n<r />', 50, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure S_utf16_default_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?><r/>', 0);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure S_utf16_UTF16_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?><r/>', 2);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure S_utf16_Windows_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?><r/>', 3);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure S_utf16_MSDos_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?><r/>', 4);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure P_utf8_mixed()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="Utf-8"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="Utf-8"?>\r\n<r />', 48, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D225574662D38223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_utf16_upper()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="UTF-16"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="UTF-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022005500540046002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure P_utf16_mixed()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="Utf-16"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="Utf-16"?>\r\n<r />', 94, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022005500740066002D003100360022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure P_utf32_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-32"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-32"?>\r\n<r />', 188, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000007500000074000000660000002D0000003300000032000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure P_utf32_upper()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="UTF-32"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="UTF-32"?>\r\n<r />', 188, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000005500000054000000460000002D0000003300000032000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure P_iso_8859_1_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="iso-8859-1"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="iso-8859-1"?>\r\n<r />', 50, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D31223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_iso_8859_1_upper()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="ISO-8859-1"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="ISO-8859-1"?>\r\n<r />', 50, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2249534F2D383835392D31223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_windows_1252_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="windows-1252"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="windows-1252"?>\r\n<r />', 52, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_windows_1252_mixed()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="Windows-1252"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="Windows-1252"?>\r\n<r />', 52, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2257696E646F77732D31323532223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_us_ascii_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="us-ascii"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="us-ascii"?>\r\n<r />', 48, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2275732D6173636969223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_us_ascii_upper()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="US-ASCII"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="US-ASCII"?>\r\n<r />', 48, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2255532D4153434949223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure P_unknown_name()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="nope"?><r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="nope"?>\r\n<r />', 90, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022006E006F007000650022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure P_iso_8859_1_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="iso-8859-1"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="iso-8859-1"?>\r\n<r><U+00E4>&#x20AC;</r>', 61, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D31223F3E0D0A3C723EE4262378323041433B3C2F723E', 'error');
    end;

    [Test]
    procedure P_windows_1252_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="windows-1252"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="windows-1252"?>\r\n<r><U+00E4><U+20AC></r>', 56, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D31323532223F3E0D0A3C723EE4803C2F723E', 'error');
    end;

    [Test]
    procedure P_us_ascii_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="us-ascii"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="us-ascii"?>\r\n<r>&#xE4;&#x20AC;</r>', 64, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2275732D6173636969223F3E0D0A3C723E26237845343B262378323041433B3C2F723E', 'ok');
    end;

    [Test]
    procedure L_utf16_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-16"?>' + Cell.LF() + '<r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n\r\n<r />', 98, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure L_utf16_upper()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="UTF-16"?>' + Cell.LF() + '<r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="UTF-16"?>\r\n\r\n<r />', 98, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022005500540046002D003100360022003F003E000D000A000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure L_iso_8859_1_lower()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="iso-8859-1"?>' + Cell.LF() + '<r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="iso-8859-1"?>\r\n\r\n<r />', 52, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D31223F3E0D0A0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure L_declaration_without_encoding()
    begin
        Cell.Parsed('<?xml version="1.0"?>' + Cell.LF() + '<r/>', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n<r />', 48, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D227574662D38223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure RT_no_declaration_parsed()
    begin
        Cell.RoundTrip('<r/>', '<?xml version="1.0" encoding="utf-16"?>\r\n<r />');
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n\r\n<r />', 98, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure RT_utf16_parsed()
    begin
        Cell.RoundTrip('<?xml version="1.0" encoding="utf-16"?><r/>', '<?xml version="1.0" encoding="utf-16"?>\r\n<r />');
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n\r\n<r />', 98, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure RT_iso_8859_1_parsed()
    begin
        Cell.RoundTrip('<?xml version="1.0" encoding="iso-8859-1"?><r/>', '<?xml version="1.0" encoding="iso-8859-1"?>\r\n<r />');
        Cell.Check('<?xml version="1.0" encoding="iso-8859-1"?>\r\n\r\n<r />', 52, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D31223F3E0D0A0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure RT_no_declaration_built()
    begin
        Cell.RoundTrip('', '<?xml version="1.0" encoding="utf-16"?>\r\n<r />');
        Cell.Check('<?xml version="1.0" encoding="utf-16"?>\r\n\r\n<r />', 98, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022007500740066002D003100360022003F003E000D000A000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure X_utf16_upper()
    begin
        Cell.Built('UTF-16', 1);
        Cell.Check('<?xml version="1.0" encoding="UTF-16" standalone=""?>\r\n<r />', 122, 'FFFE3C003F0078006D006C002000760065007200730069006F006E003D00220031002E0030002200200065006E0063006F00640069006E0067003D0022005500540046002D0031003600220020007300740061006E00640061006C006F006E0065003D00220022003F003E000D000A003C00720020002F003E00', 'error');
    end;

    [Test]
    procedure X_utf32_lower()
    begin
        Cell.Built('utf-32', 1);
        Cell.Check('<?xml version="1.0" encoding="utf-32" standalone=""?>\r\n<r />', 244, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000007500000074000000660000002D000000330000003200000022000000200000007300000074000000610000006E00000064000000610000006C0000006F0000006E000000650000003D00000022000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure X_windows_1252_lower()
    begin
        Cell.Built('windows-1252', 1);
        Cell.Check('<?xml version="1.0" encoding="windows-1252" standalone=""?>\r\n<r />', 66, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2277696E646F77732D3132353222207374616E64616C6F6E653D22223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure X_us_ascii_lower()
    begin
        Cell.Built('us-ascii', 1);
        Cell.Check('<?xml version="1.0" encoding="us-ascii" standalone=""?>\r\n<r />', 62, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2275732D617363696922207374616E64616C6F6E653D22223F3E0D0A3C72202F3E', 'ok');
    end;

    [Test]
    procedure S_utf32_default_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-32"?><r/>', 0);
        Cell.Check('<?xml version="1.0" encoding="utf-32"?>\r\n<r />', 188, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000007500000074000000660000002D0000003300000032000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure S_utf32_UTF16_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-32"?><r/>', 2);
        Cell.Check('<?xml version="1.0" encoding="utf-32"?>\r\n<r />', 188, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000007500000074000000660000002D0000003300000032000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure S_utf32_Windows_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-32"?><r/>', 3);
        Cell.Check('<?xml version="1.0" encoding="utf-32"?>\r\n<r />', 188, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000007500000074000000660000002D0000003300000032000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure S_utf32_MSDos_stream()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="utf-32"?><r/>', 4);
        Cell.Check('<?xml version="1.0" encoding="utf-32"?>\r\n<r />', 188, 'FFFE00003C0000003F000000780000006D0000006C0000002000000076000000650000007200000073000000690000006F0000006E0000003D00000022000000310000002E000000300000002200000020000000650000006E000000630000006F00000064000000690000006E000000670000003D000000220000007500000074000000660000002D0000003300000032000000220000003F0000003E0000000D0000000A0000003C00000072000000200000002F0000003E000000', 'error');
    end;

    [Test]
    procedure P_latin1_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="latin1"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="latin1"?>\r\n<r><U+00E4>&#x20AC;</r>', 57, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D226C6174696E31223F3E0D0A3C723EE4262378323041433B3C2F723E', 'error');
    end;

    [Test]
    procedure P_iso_8859_15_non_ascii()
    begin
        Cell.Parsed('<?xml version="1.0" encoding="iso-8859-15"?><r>' + Cell.NonAscii() + '</r>', 1);
        Cell.Check('<?xml version="1.0" encoding="iso-8859-15"?>\r\n<r><U+00E4><U+20AC></r>', 55, '3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D2269736F2D383835392D3135223F3E0D0A3C723EE4A43C2F723E', 'error');
    end;
}
