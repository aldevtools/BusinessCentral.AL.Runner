table 50120 "NR Row"
{
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[50]) { }
    }
    keys { key(PK; Id) { } }
}

report 50120 "NR Temp"
{
    ProcessingOnly = true;
    requestpage
    {
        SourceTable = "NR Row";
        SourceTableTemporary = true;
        layout { area(Content) { field(Note; Note) { } field(Next; Num + 1) { } field(Flag; Flag) { } field(Rw; Rw.Name) { } field(F; Rec.Name) { } } }
        var
            Note: Text;
            Num: Integer;
            Flag: Boolean;
            Rw: Record "NR Row";

        trigger OnOpenPage()
        begin
            Note := 'o0';
            Num := 5;
            Rw.Name := 'rw1';
        end;
    }
}

report 50121 "NR Stored"
{
    ProcessingOnly = true;
    requestpage
    {
        SourceTable = "NR Row";
        layout { area(Content) { field(Note; Note) { } } }
        var
            Note: Text;

        trigger OnOpenPage()
        begin
            Note := 'o0';
        end;
    }
}

report 50122 "NR One Row"
{
    ProcessingOnly = true;
    requestpage
    {
        SourceTable = "NR Row";
        SourceTableTemporary = true;
        layout { area(Content) { field(Note; Note) { } field(Name; Name) { } } }
        var
            Note: Text;
            Name: Text;

        trigger OnOpenPage()
        begin
            Rec.Id := 'A';
            Rec.Name := 'fld0';
            Rec.Insert();
            Note := 'o0';
            Name := 'var0';
        end;
    }
}

report 50123 "NR Global"
{
    ProcessingOnly = true;
    requestpage
    {
        SourceTable = "NR Row";
        SourceTableTemporary = true;
        layout { area(Content) { field(Note; Note) { } } }
        trigger OnOpenPage()
        begin
            Note := 'g0';
        end;
    }
    var
        Note: Text;
}

page 50124 "NR Page"
{
    SourceTable = "NR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(Note; Note) { } } }
    var
        Note: Text;

    trigger OnOpenPage()
    begin
        Note := 'o0';
    end;
}

report 50125 "NR Base"
{
    ProcessingOnly = true;
    requestpage
    {
        layout { area(Content) { field(Own; X) { } } }
        var
            X: Text;

        protected var
            Z: Text;

        trigger OnOpenPage()
        begin
            X := 'rp0';
            Z := 'z0';
        end;
    }
}

reportextension 50126 "NR Ext" extends "NR Base"
{
    requestpage
    {
        layout { addlast(Content) { field(FZ; Z) { } } }
    }
}

codeunit 50127 "NR Tests"
{
    Subtype = Test;

    var
        Want: Text;

    [Test]
    [HandlerFunctions('Temp')]
    procedure TempNoRowReadsBlank()
    begin
        Want := '||||';
        Report.Run(Report::"NR Temp");
    end;

    [Test]
    [HandlerFunctions('Temp')]
    procedure SecondOpenReadsBlankAgain()
    begin
        Want := '||||';
        Report.Run(Report::"NR Temp");
    end;

    [Test]
    [HandlerFunctions('TempSet')]
    procedure AfterOneSetAllShow()
    begin
        Report.Run(Report::"NR Temp");
    end;

    [Test]
    [HandlerFunctions('Stored')]
    procedure StoredNoRowReadsBlank()
    begin
        Report.Run(Report::"NR Stored");
    end;

    [Test]
    [HandlerFunctions('OneRow')]
    procedure OneRowShowsAndFieldWins()
    begin
        Report.Run(Report::"NR One Row");
    end;

    [Test]
    [HandlerFunctions('Global')]
    procedure ReportGlobalOnNoRow()
    begin
        Report.Run(Report::"NR Global");
    end;

    [Test]
    procedure PlainPageShows()
    var
        P: TestPage "NR Page";
    begin
        P.OpenEdit();
        if P.Note.Value() <> 'o0' then
            Error('page %1', P.Note.Value());
    end;

    [Test]
    [HandlerFunctions('Base')]
    procedure ExtensionSeesProtected()
    begin
        Report.Run(Report::"NR Base");
    end;

    [RequestPageHandler]
    procedure Temp(var P: TestRequestPage "NR Temp")
    var
        Got: Text;
    begin
        Got := StrSubstNo('%1|%2|%3|%4|%5', P.Note.Value(), P.Next.Value(), P.Flag.Value(), P.Rw.Value(), P.F.Value());
        if Got <> Want then
            Error('open %1', Got);
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TempSet(var P: TestRequestPage "NR Temp")
    var
        Got: Text;
    begin
        P.Flag.SetValue(true);
        Got := StrSubstNo('%1|%2|%3|%4|%5', P.Note.Value(), P.Next.Value(), P.Flag.Value(), P.Rw.Value(), P.F.Value());
        if Got <> 'o0|6|Yes|rw1|' then
            Error('after %1', Got);
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure Stored(var P: TestRequestPage "NR Stored")
    begin
        if P.Note.Value() <> '' then
            Error('stored %1', P.Note.Value());
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure OneRow(var P: TestRequestPage "NR One Row")
    begin
        if (P.Note.Value() <> 'o0') or (P.Name.Value() <> 'fld0') then
            Error('row %1 %2', P.Note.Value(), P.Name.Value());
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure Global(var P: TestRequestPage "NR Global")
    begin
        if P.Note.Value() <> '' then
            Error('global %1', P.Note.Value());
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure Base(var P: TestRequestPage "NR Base")
    begin
        if P.FZ.Value() <> 'z0' then
            Error('FZ %1', P.FZ.Value());
        P.OK().Invoke();
    end;
}
