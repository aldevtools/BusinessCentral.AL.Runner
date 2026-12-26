// Which rows the client holds after Next, Last, GoToKey, and which OnAfterGetRecord runs at OK and Close (al-runner issue 6924).
// Open reads 20 rows. A step that reaches the last held row 20, 40, 60 reads from the row before it to 20 rows further.
// At 20 rows nothing more is read. At OK and Close BC reads the current row when the last OnAfterGetRecord ran for another row.
// It also reads it after a walk to the end of 40, 60, 80 or 100 rows (not after Last).

codeunit 50114 "LT WR3 H2 Walk Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;
        Script: Text;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_19_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ok=B9|res=OK:';
        Cell(19, 'next:18;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_20_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|ok=B10|res=OK:';
        Cell(20, 'next:19;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_21_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|n19=B8 B9 B10|ok=|res=OK:';
        Cell(21, 'next:20;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_39_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19|ok=|res=OK:';
        Cell(39, 'next:38;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_40_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|n39=B19 B20|ok=B20|res=OK:';
        Cell(40, 'next:39;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_41_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19|n39=B18 B19 B20|ok=|res=OK:';
        Cell(41, 'next:40;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|ok=|res=OK:';
        Cell(45, 'next:44;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_60_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10|n39=B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B21 B22 B23 B24 B25 B26 B27 B28 B29 B30|n59=B29 B30|ok=B30|res=OK:';
        Cell(60, 'next:59;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_61_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 B1 B2 B3 B4 B5 B6 B7 B8 B9|n39=B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B21 B22 B23 B24 B25 B26 B27 B28 B29|n59=B28 B29 B30|ok=|res=OK:';
        Cell(61, 'next:60;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|ok=|res=OK:';
        Cell(45, 'ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_10_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|ok=A11|res=OK:';
        Cell(45, 'next:10;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_19_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|ok=A20|res=OK:';
        Cell(45, 'next:19;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_20_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|ok=A21|res=OK:';
        Cell(45, 'next:20;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_30_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|ok=B8|res=OK:';
        Cell(45, 'next:30;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_prev_5_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|ok=B17|res=OK:';
        Cell(45, 'next:44;prev:5;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_prev_30_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|ok=A15|res=OK:';
        Cell(45, 'next:44;prev:30;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_first_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|first=|ok=A1|res=OK:';
        Cell(45, 'next:44;first;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_last_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|last=A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B21 B22|ok=|res=OK:';
        Cell(45, 'last;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_act_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|act=B22 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20,A21,A22,A23,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,B21,B22,) B22 B22 B21 B20 B19 B18 B17 B16 B15 B14 B13 B12 B11 B10 B9 B8 B7 B6 B5 B4 B3 B2|ok=B22|res=OK:';
        Cell(45, 'next:44;act;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_val_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|val=[B22 ]B22 B22 B21 B20 B19 B18 B17 B16 B15 B14 B13 B12 B11 B10 B9 B8 B7 B6 B5 B4 B3 B2|ok=B22|res=OK:';
        Cell(45, 'next:44;val;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_sel_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|sel=v:B22|ok=|res=OK:';
        Cell(45, 'next:44;sel;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_next_44_first_next_44_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|first=|ok=|res=OK:';
        Cell(45, 'next:44;first;next:44;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_25_next_24_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 B1 B2 B3 B4 B5 B6 B7 A1|n19=B6 B7 B8 B9 B10 B11 B12|ok=|res=OK:';
        Cell(25, 'next:24;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_22_next_21_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|n19=B8 B9 B10 B11|ok=|res=OK:';
        Cell(22, 'next:21;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_80_next_79_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|n39=A39 A40 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|n59=B19 B20 B21 B22 B23 B24 B25 B26 B27 B28 B29 B30 B31 B32 B33 B34 B35 B36 B37 B38 B39 B40|n79=B39 B40|ok=B40|res=OK:';
        Cell(80, 'next:79;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_40_next_39_prev_1_next_1_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|n39=B19 B20|ok=B20|res=OK:';
        Cell(40, 'next:39;prev:1;next:1;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_40_last_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|last=A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|ok=|res=OK:';
        Cell(40, 'last;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_40_next_39_val_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|n39=B19 B20|val=B20 [B20 ]B20 B20 B19 B18 B17 B16 B15 B14 B13 B12 B11 B10 B9 B8 B7 B6 B5 B4 B3 B2 B1 A20|ok=B20|res=OK:';
        Cell(40, 'next:39;val;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_40_next_39_act_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|n39=B19 B20|act=B20 B20 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,) B20 B20 B19 B18 B17 B16 B15 B14 B13 B12 B11 B10 B9 B8 B7 B6 B5 B4 B3 B2 B1 A20|ok=B20|res=OK:';
        Cell(40, 'next:39;act;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_40_next_39_first_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20|n39=B19 B20|first=|ok=A1|res=OK:';
        Cell(40, 'next:39;first;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_42_next_39_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19|n39=B18 B19 B20 B21|ok=B19|res=OK:';
        Cell(42, 'next:39;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_20_next_19_prev_1_next_1_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|ok=B10|res=OK:';
        Cell(20, 'next:19;prev:1;next:1;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_100_next_99_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|n39=A39 A40 A41 A42 A43 A44 A45 A46 A47 A48 A49 A50 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10|n59=B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B21 B22 B23 B24 B25 B26 B27 B28 B29 B30|n79=B29 B30 B31 B32 B33 B34 B35 B36 B37 B38 B39 B40 B41 B42 B43 B44 B45 B46 B47 B48 B49 B50|n99=B49 B50|ok=B50|res=OK:';
        Cell(100, 'next:99;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_100_next_99_prev_60_ok()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|n39=A39 A40 A41 A42 A43 A44 A45 A46 A47 A48 A49 A50 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10|n59=B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B21 B22 B23 B24 B25 B26 B27 B28 B29 B30|n79=B29 B30 B31 B32 B33 B34 B35 B36 B37 B38 B39 B40 B41 B42 B43 B44 B45 B46 B47 B48 B49 B50|n99=B49 B50|ok=A40|res=OK:';
        Cell(100, 'next:99;prev:60;ok');
    end;

    local procedure Cell(Count: Integer; NewScript: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
        Lines: Page "LT WR3 Ws";
        Result: Action;
    begin
        Out := '';
        Script := NewScript;
        Log.Take();
        Fill(TempLine, Count);
        if TempLine.FindSet() then;
        Lines.SetMode('nochg', '');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Out += '|res=' + Format(Result) + ':' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            TempLine.Insert();
        end;
    end;

    local procedure Note(Step: Text; Position: Integer)
    var
        Read: Text;
    begin
        Read := Log.Take();
        if Read <> '' then
            Out += '|' + Step + Format(Position) + '=' + Read;
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 Ws")
    var
        Step: Text;
        Op: Text;
        I: Integer;
        N: Integer;
    begin
        Out += 'open=' + Log.Take();
        foreach Step in Script.Split(';') do begin
            Op := Step.Split(':').Get(1);
            N := 1;
            if Step.Contains(':') then
                Evaluate(N, Step.Split(':').Get(2));
            case Op of
                'next':
                    for I := 1 to N do begin
                        P.Next();
                        Note('n', I);
                    end;
                'prev':
                    for I := 1 to N do begin
                        P.Previous();
                        Note('p', I);
                    end;
                'first':
                    P.First();
                'last':
                    P.Last();
                'act':
                    P.SelectAllAction.Invoke();
                'val':
                    P.OrderNoFld.SetValue('X');
                'sel':
                    P.SelFld.SetValue(true);
                'ok':
                    P.OK().Invoke();
            end;
            if not (Op in ['next', 'prev']) then
                Out += '|' + Op + '=' + Log.Take();
        end;
    end;
}

codeunit 50115 "LT WR3 H2 List Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;
        Script: Text;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_21_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|n19=B8 B9 B10|ok=|res=OK:';
        Cell(21, 'next:20;ok');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H2_45_end()
    begin
        Expected := 'open=A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|n19=A19 A20 A21 A22 A23 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17|n39=B16 B17 B18 B19 B20 B21 B22|ok=|res=OK:';
        Cell(45, 'next:44;ok');
    end;

    local procedure Cell(Count: Integer; NewScript: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
        Lines: Page "LT WR3 List";
        Result: Action;
    begin
        Out := '';
        Script := NewScript;
        Log.Take();
        Fill(TempLine, Count);
        if TempLine.FindSet() then;
        Lines.SetMode('nochg', '');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Out += '|res=' + Format(Result) + ':' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            TempLine.Insert();
        end;
    end;

    local procedure Note(Step: Text; Position: Integer)
    var
        Read: Text;
    begin
        Read := Log.Take();
        if Read <> '' then
            Out += '|' + Step + Format(Position) + '=' + Read;
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 List")
    var
        Step: Text;
        Op: Text;
        I: Integer;
        N: Integer;
    begin
        Out += 'open=' + Log.Take();
        foreach Step in Script.Split(';') do begin
            Op := Step.Split(':').Get(1);
            N := 1;
            if Step.Contains(':') then
                Evaluate(N, Step.Split(':').Get(2));
            case Op of
                'next':
                    for I := 1 to N do begin
                        P.Next();
                        Note('n', I);
                    end;
                'prev':
                    for I := 1 to N do begin
                        P.Previous();
                        Note('p', I);
                    end;
                'first':
                    P.First();
                'last':
                    P.Last();
                'act':
                    P.SelectAllAction.Invoke();
                'val':
                    P.OrderNoFld.SetValue('X');
                'sel':
                    P.SelFld.SetValue(true);
                'ok':
                    P.OK().Invoke();
            end;
            if not (Op in ['next', 'prev']) then
                Out += '|' + Op + '=' + Log.Take();
        end;
    end;
}

codeunit 50116 "LT WR3 H5 View Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;

    [Test]
    procedure H5_1_nogoto()
    begin
        Expected := 'open:A1|close:';
        Cell(1, 0);
    end;

    [Test]
    procedure H5_1_first()
    begin
        Expected := 'open:A1|go:|close:';
        Cell(1, 1);
    end;

    [Test]
    procedure H5_19_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|close:';
        Cell(19, 0);
    end;

    [Test]
    procedure H5_19_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:';
        Cell(19, 1);
    end;

    [Test]
    procedure H5_19_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A2';
        Cell(19, 2);
    end;

    [Test]
    procedure H5_19_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A10';
        Cell(19, 10);
    end;

    [Test]
    procedure H5_19_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A18';
        Cell(19, 18);
    end;

    [Test]
    procedure H5_19_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A19';
        Cell(19, 19);
    end;

    [Test]
    procedure H5_20_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|close:';
        Cell(20, 0);
    end;

    [Test]
    procedure H5_20_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:';
        Cell(20, 1);
    end;

    [Test]
    procedure H5_20_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A2';
        Cell(20, 2);
    end;

    [Test]
    procedure H5_20_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A10';
        Cell(20, 10);
    end;

    [Test]
    procedure H5_20_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A19';
        Cell(20, 19);
    end;

    [Test]
    procedure H5_20_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A20';
        Cell(20, 20);
    end;

    [Test]
    procedure H5_21_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|close:';
        Cell(21, 0);
    end;

    [Test]
    procedure H5_21_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:';
        Cell(21, 1);
    end;

    [Test]
    procedure H5_21_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A2';
        Cell(21, 2);
    end;

    [Test]
    procedure H5_21_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A11';
        Cell(21, 11);
    end;

    [Test]
    procedure H5_21_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21|close:A20';
        Cell(21, 20);
    end;

    [Test]
    procedure H5_21_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21|close:';
        Cell(21, 21);
    end;

    [Test]
    procedure H5_45_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|close:';
        Cell(45, 0);
    end;

    [Test]
    procedure H5_45_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:';
        Cell(45, 1);
    end;

    [Test]
    procedure H5_45_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A2';
        Cell(45, 2);
    end;

    [Test]
    procedure H5_45_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|close:A23';
        Cell(45, 23);
    end;

    [Test]
    procedure H5_45_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close:A44';
        Cell(45, 44);
    end;

    [Test]
    procedure H5_45_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close:';
        Cell(45, 45);
    end;

    [Test]
    procedure H5_45_r21()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|close:A21';
        Cell(45, 21);
    end;

    [Test]
    procedure H5_45_r40()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close:A40';
        Cell(45, 40);
    end;

    local procedure Cell(Count: Integer; Target: Integer)
    var
        Line: Record "LT WR2 Line";
        P: TestPage "LT WR3 AGR";
        N: Integer;
    begin
        Line.DeleteAll();
        for N := 1 to Count do begin
            Line.Init();
            Line."Document No." := 'P1';
            Line."Line No." := N * 10000;
            Line.Tag := 'A' + Format(N);
            Line.Insert();
        end;
        Log.Take();
        P.OpenView();
        Out := 'open:' + Log.Take();
        if Target > 0 then begin
            P.GoToKey('P1', Target * 10000);
            Out += '|go:' + Log.Take();
        end;
        P.Close();
        Out += '|close:' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;
}

codeunit 50117 "LT WR3 H5 Edit Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;

    [Test]
    procedure H5_1_nogoto()
    begin
        Expected := 'open:A1|close:';
        Cell(1, 0);
    end;

    [Test]
    procedure H5_1_first()
    begin
        Expected := 'open:A1|go:|close:';
        Cell(1, 1);
    end;

    [Test]
    procedure H5_19_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|close:';
        Cell(19, 0);
    end;

    [Test]
    procedure H5_19_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:';
        Cell(19, 1);
    end;

    [Test]
    procedure H5_19_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A2';
        Cell(19, 2);
    end;

    [Test]
    procedure H5_19_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A10';
        Cell(19, 10);
    end;

    [Test]
    procedure H5_19_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A18';
        Cell(19, 18);
    end;

    [Test]
    procedure H5_19_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A1|go:|close:A19';
        Cell(19, 19);
    end;

    [Test]
    procedure H5_20_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|close:';
        Cell(20, 0);
    end;

    [Test]
    procedure H5_20_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:';
        Cell(20, 1);
    end;

    [Test]
    procedure H5_20_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A2';
        Cell(20, 2);
    end;

    [Test]
    procedure H5_20_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A10';
        Cell(20, 10);
    end;

    [Test]
    procedure H5_20_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A19';
        Cell(20, 19);
    end;

    [Test]
    procedure H5_20_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A20';
        Cell(20, 20);
    end;

    [Test]
    procedure H5_21_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|close:';
        Cell(21, 0);
    end;

    [Test]
    procedure H5_21_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:';
        Cell(21, 1);
    end;

    [Test]
    procedure H5_21_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A2';
        Cell(21, 2);
    end;

    [Test]
    procedure H5_21_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A11';
        Cell(21, 11);
    end;

    [Test]
    procedure H5_21_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21|close:A20';
        Cell(21, 20);
    end;

    [Test]
    procedure H5_21_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21|close:';
        Cell(21, 21);
    end;

    [Test]
    procedure H5_45_nogoto()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|close:';
        Cell(45, 0);
    end;

    [Test]
    procedure H5_45_first()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:';
        Cell(45, 1);
    end;

    [Test]
    procedure H5_45_second()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:|close:A2';
        Cell(45, 2);
    end;

    [Test]
    procedure H5_45_middle()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|close:A23';
        Cell(45, 23);
    end;

    [Test]
    procedure H5_45_far()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close:A44';
        Cell(45, 44);
    end;

    [Test]
    procedure H5_45_last()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close:';
        Cell(45, 45);
    end;

    [Test]
    procedure H5_45_r21()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40|close:A21';
        Cell(45, 21);
    end;

    [Test]
    procedure H5_45_r40()
    begin
        Expected := 'open:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|go:A19 A20 A21 A22 A23 A24 A25 A26 A27 A28 A29 A30 A31 A32 A33 A34 A35 A36 A37 A38 A39 A40 A39 A40 A41 A42 A43 A44 A45|close:A40';
        Cell(45, 40);
    end;

    local procedure Cell(Count: Integer; Target: Integer)
    var
        Line: Record "LT WR2 Line";
        P: TestPage "LT WR3 AGR";
        N: Integer;
    begin
        Line.DeleteAll();
        for N := 1 to Count do begin
            Line.Init();
            Line."Document No." := 'P1';
            Line."Line No." := N * 10000;
            Line.Tag := 'A' + Format(N);
            Line.Insert();
        end;
        Log.Take();
        P.OpenEdit();
        Out := 'open:' + Log.Take();
        if Target > 0 then begin
            P.GoToKey('P1', Target * 10000);
            Out += '|go:' + Log.Take();
        end;
        P.Close();
        Out += '|close:' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;
}
