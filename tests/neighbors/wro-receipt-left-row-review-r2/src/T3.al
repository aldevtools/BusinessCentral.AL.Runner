codeunit 50152 "P2 H3 Counts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Expected: Text;
        Log: Codeunit "P2 Log";
        Out: Text;
        Steps: Text;
        Phase: Integer;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_1_Open()
    begin
        Expected := 'open=A1:A1|all=A1:A1 S(A1,) A1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|next2=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_1_OrdP2()
    begin
        Expected := 'open=A1:A1|ord:P2=ok::[A1 ]A1|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|next2=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(1, '', 'ord:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_1_NoneBlank()
    begin
        Expected := 'open=A1:A1|ord:P9=ok::[A1 ]A1|ord:=ok:A1:[ ] A1|all=A1:A1 S(A1,) A1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|next2=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, '', 'ord:P9;ord:');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_1_FsItem()
    begin
        Expected := 'open=A1:A1|fsno:I3=ok::|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|next2=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(1, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_2_Open()
    begin
        Expected := 'open=A1:A1 B1 A1|all=A1:A1 S(A1,B1,) A1 A1 B1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,B1,|ok=ok|res=OK:B1 || next=Yes:B1:|next2=No:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(2, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_2_OrdP2()
    begin
        Expected := 'open=A1:A1 B1 A1|ord:P2=ok:B1:[A1 ]A1 B1|all=B1:B1 S(B1,) B1 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,|ok=ok|res=OK: || next=No:B1:|next2=No:B1:|sel=ok:B1:v:B1|ok=ok|res=OK:';
        Cell(2, '', 'ord:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_2_NoneBlank()
    begin
        Expected := 'open=A1:A1 B1 A1|ord:P9=ok::[A1 ]A1|ord:=ok:B1:[ ] B1 A1|all=B1:B1 B1 S(A1,B1,) B1 B1 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,B1,|ok=ok|res=OK:B1 || next=No:B1:|next2=No:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(2, '', 'ord:P9;ord:');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_2_FsItem()
    begin
        Expected := 'open=A1:A1 B1 A1|fsno:I3=ok::|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|next2=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(2, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_19_Open()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|all=A1:A1 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,) A1 A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,|ok=ok|res=OK:B9 || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(19, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_19_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B1|all=B1:B1 S(B1,B2,B3,B4,B5,B6,B7,B8,B9,) B1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,B6,B7,B8,B9,|ok=ok|res=OK:B9 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(19, '', 'ord:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_19_NoneBlank()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ord:P9=ok::[A1 ]A1|ord:=ok:B9:[ ] B9 B8 B7 B6 B5 B4 B3 B2 B1 A10 A9 A8 A7 A6 A5 A4 A3 A2 A1|all=B9:B9 B9 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,) B9 B9 B8 B7 B6 B5 B4 B3 B2 B1 A10 A9 A8 A7 A6 A5 A4 A3 A2 A1|ok=ok|res=OK:B9 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,|ok=ok|res=OK:B9 || next=No:B9:|next2=No:B9:|sel=ok:B9:B9 v:B9|ok=ok|res=OK:';
        Cell(19, '', 'ord:P9;ord:');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_19_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(19, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_20_Open()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|all=A1:A1 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,) A1 A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,|ok=ok|res=OK:B10 || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(20, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_20_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B1|all=B1:B1 S(B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,) B1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,|ok=ok|res=OK:B10 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(20, '', 'ord:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_20_NoneBlank()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|ord:P9=ok::[A1 ]A1|ord:=ok:B10:[ ] B10 B9 B8 B7 B6 B5 B4 B3 B2 B1 A10 A9 A8 A7 A6 A5 A4 A3 A2 A1|all=B10:B10 B10 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,) B10 B10 B9 B8 B7 B6 B5 B4 B3 B2 B1 A10 A9 A8 A7 A6 A5 A4 A3 A2 A1|ok=ok|res=OK:B10 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,|ok=ok|res=OK:B10 || next=No:B10:|next2=No:B10:|sel=ok:B10:B10 v:B10|ok=ok|res=OK:';
        Cell(20, '', 'ord:P9;ord:');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_20_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(20, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_21_Open()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|all=A1:A1 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,) A1 A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,|ok=ok|res=OK: || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(21, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_21_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B1|all=B1:B1 S(B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,) B1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,|ok=ok|res=OK:B10 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(21, '', 'ord:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_21_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(21, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_39_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B1|all=B1:B1 S(B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,) B1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,|ok=ok|res=OK:B19 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(39, '', 'ord:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_39_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(39, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_40_Open()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|all=A1:A1 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,) A1 A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,|ok=ok|res=OK:B20 || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(40, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_40_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(40, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_41_Open()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|all=A1:A1 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20,A21,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,) A1 A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20,A21,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,|ok=ok|res=OK: || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(41, '', '');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_41_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(41, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_45_FsItem()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=OK: || first=Yes:A3:|rows=A3,B3,|ok=ok|res=OK: || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|ok=ok|res=OK:';
        Cell(45, '', 'fsno:I3');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_21_NoneBlank()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 B1 B2 B3 B4 B5 B6 B7 B8 B9 A1|ord:P9=ok::[A1 ]A1|ord:=ok:B10:[ ] B10 B9 B8 B7 B6 B5 B4 B3 B2 B1 A11 A10 A9 A8 A7 A6 A5 A4 A3 A2 A1|all=B10:B10 B10 S(A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,) B10 B10 B9 B8 B7 B6 B5 B4 B3 B2 B1 A11 A10 A9 A8 A7 A6 A5 A4 A3 A2 A1|ok=ok|res=OK:B10 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,|ok=ok|res=OK:B10 || next=No:B10:|next2=No:B10:|sel=ok:B10:B10 v:B10|ok=ok|res=OK:';
        Cell(21, '', 'ord:P9;ord:');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H3_40_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 A11 A12 A13 A14 A15 A16 A17 A18 A19 A20 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B1|all=B1:B1 S(B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,) B1 B1 B2 B3 B4 B5 B6 B7 B8 B9 B10 B11 B12 B13 B14 B15 B16 B17 B18 B19 B20 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,B6,B7,B8,B9,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B20,|ok=ok|res=OK:B20 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(40, '', 'ord:P2');
    end;

    local procedure Cell(Count: Integer; Mode: Text; NewSteps: Text)
    var
        TempLine: Record "P2 Line" temporary;
        Lines: Page "P2 Base";
        Result: Action;
    begin
        Out := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "P2 Line" temporary; Count: Integer)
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
            TempLine."No." := 'I' + Format(Nr);
            TempLine."Planned Receipt Date" := 20260120D;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            if TempLine.Tag = 'A3' then TempLine."Planned Receipt Date" := 20260115D;
            if TempLine.Tag = 'B4' then TempLine."Planned Receipt Date" := 20260117D;
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryStep(var P: TestPage "P2 Base"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord': P.OrderNoFld.SetValue(Arg);
            'date': begin Evaluate(Days, Arg); P.PlannedDateFld.SetValue(20260120D + Days); end;
            'fsno': P.Filter.SetFilter("No.", Arg);
            'goto': P.GoToKey(CopyStr(Arg, 1, 2), 30000);
            'sel': P.SelFld.SetValue(true);
            
            'act': P.SelectAllAction.Invoke();
        end;
    end;
    [TryFunction]
    local procedure TryOk(var P: TestPage "P2 Base")
    begin
        P.OK().Invoke();
    end;
    [ModalPageHandler]
    procedure HH(var P: TestPage "P2 Base")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do
            if Step <> '' then begin
                if TryStep(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                    Outcome := 'ok'
                else
                    Outcome := GetLastErrorCode();
                ClearLastError();
                if Phase = 1 then
                    Out += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
            end;
        Log.Take();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Out += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Out += 'first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.Tag.Value() <> '' then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Out += '|rows=' + Rows;
                    Log.Take();
                end;
            3:
                begin
                    Out += 'next=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Out += '|next2=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TryStep(P, 'sel', '') then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOk(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Out += '|ok=' + Outcome;
    end;
}
