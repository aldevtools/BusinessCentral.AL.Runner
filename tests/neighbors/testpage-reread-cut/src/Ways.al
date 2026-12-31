// One table and page per way to a report run, so that the modify code of each reaches the report on that way only.
// Every way keeps main's answer: nothing is saved before the action, and the modify code runs once, at the Close.
codeunit 50140 "Cut Ways"
{
    SingleInstance = true;

    var
        Modifies: Integer;
        Steps: Text;

    procedure Reset()
    begin
        Modifies := 0;
        Steps := '';
    end;

    procedure Hit()
    begin
        Modifies += 1;
    end;

    procedure Step(S: Text)
    begin
        Steps += StrSubstNo('%1 modify=%2; ', S, Modifies);
    end;

    procedure AllSteps(): Text
    begin
        exit(Steps);
    end;

    [TryFunction]
    procedure TryReport()
    begin
        Report.RunModal(Report::"Cut Rep");
    end;
}

codeunit 50141 "Cut Way Tests"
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
        Ways.Step('act');
    end;

    local procedure Done(Stored: Text)
    begin
        Ways.Step('closed');
        Error('%1stored=%2 err=%3', Ways.AllSteps(), Stored, GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure EventOnly()
    var
        Row: Record "Cut W Event";
        P: TestPage "Cut W Event";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure ValidateOnly()
    var
        Row: Record "Cut W Validate";
        P: TestPage "Cut W Validate";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure InsertTrueOnly()
    var
        Row: Record "Cut W Insert";
        P: TestPage "Cut W Insert";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure VarRunOnly()
    var
        Row: Record "Cut W VarRun";
        P: TestPage "Cut W VarRun";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure RequestPageOnly()
    var
        Row: Record "Cut W Request";
        P: TestPage "Cut W Request";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    procedure IdInVariableOnly()
    var
        Row: Record "Cut W Unknown";
        P: TestPage "Cut W Unknown";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    procedure TryFunctionOnly()
    var
        Row: Record "Cut W Try";
        P: TestPage "Cut W Try";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [Test]
    [HandlerFunctions('ReportInMessage')]
    procedure MessageHandlerOnly()
    var
        Row: Record "Cut W Message";
        P: TestPage "Cut W Message";
        O: TestPage "Cut Other Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        asserterror P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    // A subscriber puts another report in the place of the one the modify code names.
    [Test]
    procedure SubstitutedReportOnly()
    var
        Row: Record "Cut W Subst";
        P: TestPage "Cut W Subst";
        O: TestPage "Cut Other Card";
        Substitute: Codeunit "Cut Substitute";
    begin
        BindSubscription(Substitute);
        Row.Id := 1;
        Row.Insert();
        Opened(O);
        P.OpenEdit();
        P.TxtF.SetValue('typed');
        Acted(O);
        P.Close();
        Row.Get(1);
        Done(Row.Txt);
    end;

    [RequestPageHandler]
    procedure CancelRequest(var RequestPage: TestRequestPage "Cut Rep")
    begin
        RequestPage.Cancel().Invoke();
    end;

    [MessageHandler]
    procedure ReportInMessage(Msg: Text[1024])
    begin
        Report.RunModal(Report::"Cut Rep");
    end;
}

// The cells' report shape, so that only the substitution keeps the modify code from being read.
report 50150 "Cut W Plain"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}

report 50151 "Cut W Substituting"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Step('substitute ran');
    end;
}

codeunit 50152 "Cut Substitute"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure Substitute(ReportId: Integer; var NewReportId: Integer)
    begin
        if ReportId = Report::"Cut W Plain" then
            NewReportId := Report::"Cut W Substituting";
    end;
}

table 50149 "Cut W Subst"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Hit();
        Report.RunModal(Report::"Cut W Plain");
    end;
}

page 50149 "Cut W Subst"
{
    PageType = Card;
    SourceTable = "Cut W Subst";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

table 50141 "Cut W Event"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
        Events: Codeunit "Cut Events";
    begin
        Ways.Hit();
        Events.Raise();
    end;
}

table 50142 "Cut W Validate"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
        Trig: Record "Cut Trig";
    begin
        Ways.Hit();
        Trig.Validate(Id, 1);
    end;
}

table 50143 "Cut W Insert"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
        Trig: Record "Cut Trig";
    begin
        Ways.Hit();
        Trig.Id := 1;
        Trig.Insert(true);
    end;
}

table 50144 "Cut W VarRun"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Hit();
        Codeunit.Run(Codeunit::"Cut VarRun");
    end;
}

table 50145 "Cut W Request"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Hit();
        Codeunit.Run(Codeunit::"Cut RequestPage");
    end;
}

table 50146 "Cut W Unknown"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
        CodeunitId: Integer;
    begin
        Ways.Hit();
        CodeunitId := Codeunit::"Cut Run";
        Codeunit.Run(CodeunitId);
    end;
}

table 50147 "Cut W Try"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Hit();
        if not Ways.TryReport() then
            Error('try failed');
    end;
}

table 50148 "Cut W Message"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        Ways: Codeunit "Cut Ways";
    begin
        Ways.Hit();
        Message('m');
    end;
}

page 50141 "Cut W Event"
{
    PageType = Card;
    SourceTable = "Cut W Event";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50142 "Cut W Validate"
{
    PageType = Card;
    SourceTable = "Cut W Validate";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50143 "Cut W Insert"
{
    PageType = Card;
    SourceTable = "Cut W Insert";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50144 "Cut W VarRun"
{
    PageType = Card;
    SourceTable = "Cut W VarRun";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50145 "Cut W Request"
{
    PageType = Card;
    SourceTable = "Cut W Request";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50146 "Cut W Unknown"
{
    PageType = Card;
    SourceTable = "Cut W Unknown";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50147 "Cut W Try"
{
    PageType = Card;
    SourceTable = "Cut W Try";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50148 "Cut W Message"
{
    PageType = Card;
    SourceTable = "Cut W Message";
    layout { area(Content) { field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}
