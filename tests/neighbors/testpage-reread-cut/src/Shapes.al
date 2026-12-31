// One table and page per report shape that the cells do not show: the cells' report is ProcessingOnly with an empty request
// page and nothing else. Every shape here keeps main's answer: nothing is saved before the action.
codeunit 50180 "Cut Shape Tests"
{
    Subtype = Test;

    var
        Ways: Codeunit "Cut Ways";

    local procedure Opened(var O: TestPage "Cut Other Card")
    begin
        Commit();
        O.OpenEdit();
        Ways.Reset();
    end;

    local procedure Acted(var O: TestPage "Cut Other Card")
    begin
        O.Ping.Invoke();
        Look('act');
    end;

    local procedure Look(At: Text)
    var
        Mark: Record "Cut S Mark";
    begin
        if Mark.Get(1) then
            At += ' marked';
        Ways.Step(At);
    end;

    local procedure Done()
    begin
        Ways.Step(GetLastErrorText());
        Error(Ways.AllSteps());
    end;

    [Test]
    procedure NoRequestPage_Ran()
    var
        Row: Record "Cut S Ran";
        P: TestPage "Cut S Ran";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure NoRequestPage_Writes()
    var
        Row: Record "Cut S Write";
        P: TestPage "Cut S Write";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure NoRequestPage_Raises()
    var
        Row: Record "Cut S Raise";
        P: TestPage "Cut S Raise";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure NoRequestPage_RunRequestPage()
    var
        Row: Record "Cut S Request";
        P: TestPage "Cut S Request";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure NotProcessingOnly()
    var
        Row: Record "Cut S Output";
        P: TestPage "Cut S Output";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure QuitInOnInitReport()
    var
        Row: Record "Cut S Quit";
        P: TestPage "Cut S Quit";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure ErrorInOnInitReport()
    var
        Row: Record "Cut S InitErr";
        P: TestPage "Cut S InitErr";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure OnOpenPageCode()
    var
        Row: Record "Cut S Open";
        P: TestPage "Cut S Open";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure SaveValues()
    var
        Row: Record "Cut S Saved";
        P: TestPage "Cut S Saved";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure UseSystemPrinter()
    var
        Row: Record "Cut S Printer";
        P: TestPage "Cut S Printer";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;

    [Test]
    procedure DefaultLayout()
    var
        Row: Record "Cut S Layout";
        P: TestPage "Cut S Layout";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror
        begin
            P.Close();
            Look('closed');
            Error('NOERR');
        end;
        Done();
    end;
}

table 50180 "Cut S Mark"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

report 50181 "Cut S Ran"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Step('report');
    end;
}

report 50182 "Cut S Write"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Mark: Record "Cut S Mark";
    begin
        Mark.Id := 1;
        Mark.Insert();
    end;
}

report 50183 "Cut S Raise"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Error('report boom');
    end;
}

report 50184 "Cut S Request"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnInitReport()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Step('init');
    end;
}

report 50185 "Cut S Output"
{
    requestpage { layout { area(Content) { } } }

    trigger OnInitReport()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Step('init');
    end;
}

report 50186 "Cut S Quit"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }

    trigger OnInitReport()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Step('init');
        CurrReport.Quit();
    end;
}

report 50187 "Cut S InitErr"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }

    trigger OnInitReport()
    begin
        Error('init boom');
    end;
}

report 50188 "Cut S Open"
{
    ProcessingOnly = true;
    requestpage
    {
        layout { area(Content) { } }

        trigger OnOpenPage()
        var
            Ways: Codeunit "Cut Ways";
        begin
            Ways.Step('open');
        end;
    }
}

report 50189 "Cut S Saved"
{
    ProcessingOnly = true;
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { } }
    }
}

report 50190 "Cut S Printer"
{
    ProcessingOnly = true;
    UseSystemPrinter = true;
    requestpage { layout { area(Content) { } } }
}

report 50191 "Cut S Layout"
{
    ProcessingOnly = true;
    DefaultLayout = Word;
    requestpage { layout { area(Content) { } } }
}

table 50181 "Cut S Ran"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Ran");
    end;
}

table 50182 "Cut S Write"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Write");
    end;
}

table 50183 "Cut S Raise"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Raise");
    end;
}

table 50184 "Cut S Request"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
    begin
        if Report.RunRequestPage(Report::"Cut S Request") = '' then
            Ways.Step('empty');
    end;
}

table 50185 "Cut S Output"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Output");
    end;
}

table 50186 "Cut S Quit"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Quit");
    end;
}

table 50187 "Cut S InitErr"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S InitErr");
    end;
}

table 50188 "Cut S Open"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Open");
    end;
}

table 50189 "Cut S Saved"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Saved");
    end;
}

table 50190 "Cut S Printer"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Printer");
    end;
}

table 50191 "Cut S Layout"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        Report.RunModal(Report::"Cut S Layout");
    end;
}

page 50181 "Cut S Ran"
{
    PageType = Card;
    SourceTable = "Cut S Ran";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50182 "Cut S Write"
{
    PageType = Card;
    SourceTable = "Cut S Write";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50183 "Cut S Raise"
{
    PageType = Card;
    SourceTable = "Cut S Raise";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50184 "Cut S Request"
{
    PageType = Card;
    SourceTable = "Cut S Request";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50185 "Cut S Output"
{
    PageType = Card;
    SourceTable = "Cut S Output";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50186 "Cut S Quit"
{
    PageType = Card;
    SourceTable = "Cut S Quit";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50187 "Cut S InitErr"
{
    PageType = Card;
    SourceTable = "Cut S InitErr";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50188 "Cut S Open"
{
    PageType = Card;
    SourceTable = "Cut S Open";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50189 "Cut S Saved"
{
    PageType = Card;
    SourceTable = "Cut S Saved";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50190 "Cut S Printer"
{
    PageType = Card;
    SourceTable = "Cut S Printer";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50191 "Cut S Layout"
{
    PageType = Card;
    SourceTable = "Cut S Layout";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}
