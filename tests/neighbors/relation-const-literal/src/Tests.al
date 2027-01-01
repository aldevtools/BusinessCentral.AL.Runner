codeunit 50101 "CL Tests"
{
    Subtype = Test;

    local procedure Code2(I: Integer): Code[10]
    var
        D: Text;
    begin
        D := Format(I);
        if I < 10 then
            D := '0' + D;
        exit('M' + D);
    end;

    local procedure Seed()
    var
        C: Record "CL Class";
        U: Record "CL User";
        Names: List of [Text];
        I: Integer;
    begin
        C.DeleteAll();
        U.DeleteAll();
        Names := '(A),A|B,A&B,A..B,<A,>A,=A,<>A,A*,A?,@a,A''B, A,A ,A,B'.Split(',');
        C.Code := 'M00';
        C.Insert();
        for I := 1 to 16 do begin
            C.Init();
            C.Code := Code2(I);
            C.Opt := I;
            C.Enm := Enum::"CL Kind".FromInteger(I);
            C.Cd := CopyStr(Names.Get(I), 1, 10);
            C.Tx := CopyStr(Names.Get(I), 1, 10);
            C.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryValidate(FieldNo: Integer; Value: Code[10])
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"CL User");
        F := R.Field(FieldNo);
        F.Validate(Value);
    end;

    local procedure Accepted(FieldNo: Integer) S: Text
    var
        I: Integer;
    begin
        for I := 0 to 16 do
            if TryValidate(FieldNo, Code2(I)) then
                S += Code2(I) + ' ';
    end;

    local procedure Check(FieldNo: Integer; Expected: Text; var Wrong: Text)
    var
        Got: Text;
    begin
        Got := DelChr(Accepted(FieldNo), '>', ' ');
        if Got <> Expected then
            Wrong += Format(FieldNo) + '=' + Got + ';';
    end;

    local procedure Report(Wrong: Text)
    begin
        if Wrong <> '' then
            Error(Wrong);
    end;

    local procedure OwnRow(Base: Integer; First: Integer; Last: Integer)
    var
        I: Integer;
        Wrong: Text;
    begin
        Seed();
        for I := First to Last do
            Check(Base + I, Code2(I), Wrong);
        Report(Wrong);
    end;

    [Test]
    procedure OptionConstSpecial()
    begin
        OwnRow(10, 1, 14);
    end;

    [Test]
    procedure OptionConstPlain()
    begin
        OwnRow(10, 15, 15);
    end;

    [Test]
    procedure EnumConstSpecial()
    begin
        OwnRow(30, 1, 14);
    end;

    [Test]
    procedure EnumConstPlain()
    begin
        OwnRow(30, 15, 15);
    end;

    [Test]
    procedure CodeConstSpecial()
    begin
        OwnRow(50, 1, 12);
    end;

    [Test]
    procedure CodeConstBlankAtAnEnd()
    var
        Wrong: Text;
    begin
        Seed();
        Check(63, 'M13 M14 M15', Wrong);
        Check(64, 'M13 M14 M15', Wrong);
        Check(65, 'M13 M14 M15', Wrong);
        Report(Wrong);
    end;

    [Test]
    procedure TextConstSpecial()
    begin
        OwnRow(70, 1, 12);
    end;

    [Test]
    procedure TextConstBlankAtAnEnd()
    var
        Wrong: Text;
    begin
        Seed();
        Check(83, 'M13', Wrong);
        Check(84, 'M14 M15', Wrong);
        Check(85, 'M14 M15', Wrong);
        Report(Wrong);
    end;

    [Test]
    procedure OptionFilterQuotedIdentifier()
    var
        Wrong: Text;
    begin
        Seed();
        Check(91, 'M02', Wrong);
        Check(92, 'M01', Wrong);
        Report(Wrong);
    end;

    [Test]
    procedure OptionFilterStringStaysFilterText()
    var
        Wrong: Text;
    begin
        Seed();
        Check(93, 'M13', Wrong);
        Check(94, 'M13 M16', Wrong);
        Report(Wrong);
    end;

    [Test]
    procedure CodeFilterStringStaysFilterText()
    var
        Wrong: Text;
    begin
        Seed();
        Check(95, 'M13 M14 M15 M16', Wrong);
        Report(Wrong);
    end;

    [Test]
    procedure EnumFilterQuotedIdentifierKeepsMain()
    begin
        Seed();
        Error(Accepted(96));
    end;

    [Test]
    procedure CalcFormulaKeepsMain()
    var
        U: Record "CL User";
    begin
        Seed();
        U.CalcFields(N1, N2, N3, N4, N5);
        Error('%1 %2 %3 %4 %5', U.N1, U.N2, U.N3, U.N4, U.N5);
    end;

    [Test]
    procedure RenameFollowsThePlainMember()
    var
        C: Record "CL Class";
        U: Record "CL User";
    begin
        Seed();
        U.PK := 1;
        U.Validate(O15, 'M15');
        U.Insert();
        C.Get('M15');
        C.Rename('Z15');
        U.Get(1);
        Error(U.O15);
    end;

    [Test]
    procedure RenameFollowsTheLiteralReading()
    var
        C: Record "CL Class";
        U: Record "CL User";
    begin
        Seed();
        U.PK := 1;
        U.O2 := 'M02';
        U.Insert();
        C.Get('M02');
        C.Rename('Z02');
        U.Get(1);
        Error(U.O2);
    end;

    [Test]
    procedure RenameLeavesARowOnlyTheFilterReadingTakes()
    var
        C: Record "CL Class";
        U: Record "CL User";
    begin
        Seed();
        U.PK := 1;
        U.O2 := 'M16';
        U.Insert();
        C.Get('M16');
        C.Rename('Z16');
        U.Get(1);
        Error(U.O2);
    end;

    [Test]
    procedure RenameWithoutAReferenceKeepsMain()
    var
        C: Record "CL Class";
    begin
        Seed();
        C.Get('M16');
        C.Rename('Z16');
        C.Get('Z16');
    end;

    [Test]
    procedure RejectedValueErrorText()
    var
        U: Record "CL User";
    begin
        Seed();
        asserterror U.Validate(O2, 'M15');
        Error(GetLastErrorCode() + ' ' + GetLastErrorText());
    end;
}
