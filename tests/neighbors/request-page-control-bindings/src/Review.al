// The cells that decided the second round of review (corpus pull request 3134): the field's own properties, a control with
// another property, a refused Option entry, SaveValues after a procedure call, and the parameters text read back.
table 77175 "NB RV Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dec; Decimal) { DecimalPlaces = 0 : 0; }
        field(3; Opt; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'Uno,Dos'; }
        field(4; Num; Integer) { }
        field(5; Cd; Code[10]) { }
    }
    keys { key(PK; Id) { } }
}

table 77176 "NB RV Seen"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[100]) { } }
    keys { key(PK; Id) { } }
}

report 77175 "NB RV Report"
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(CapCode; Cde) { ApplicationArea = All; Caption = 'Cap'; }
                field(FieldDec; Setup.Dec) { ApplicationArea = All; }
                field(FieldOpt; Setup.Opt) { ApplicationArea = All; }
                field(CapOpt; Opt) { ApplicationArea = All; OptionCaption = 'Uno,Dos'; }
                field(PlainOpt; Opt2) { ApplicationArea = All; }
                field(NotEditable; Setup.Opt) { ApplicationArea = All; Editable = false; }
            }
        }
    }
    var
        Setup: Record "NB RV Setup";
        Cde: Code[10];
        Opt: Option Alpha,Beta;
        Opt2: Option Alpha,Beta;
}

report 77176 "NB RV Stored"
{
    ProcessingOnly = true;
    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(FieldNum; Setup.Num) { ApplicationArea = All; }
                field(SectionCode; SectionVar) { ApplicationArea = All; }
                field(FieldCd; Setup.Cd) { ApplicationArea = All; }
            }
        }
        var
            SectionVar: Code[10];
    }

    var
        Setup: Record "NB RV Setup";

    trigger OnPreReport()
    var
        Seen: Record "NB RV Seen";
    begin
        Seen.Id := 1;
        Seen.Txt := StrSubstNo('%1|%2', Setup.Num, Setup.Cd);
        if not Seen.Insert() then
            Seen.Modify();
    end;

    procedure Touch()
    begin
    end;
}

codeunit 77177 "NB RV Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CodeCaseHandler')]
    procedure CaptionedCodeCase()
    begin
        Report.RunModal(Report::"NB RV Report");
    end;

    [Test]
    [HandlerFunctions('DecimalHandler')]
    procedure FieldDecimalPlaces()
    begin
        Report.RunModal(Report::"NB RV Report");
    end;

    [Test]
    [HandlerFunctions('FieldCaptionHandler')]
    procedure FieldOptionCaptionMember()
    begin
        Report.RunModal(Report::"NB RV Report");
    end;

    [Test]
    [HandlerFunctions('ControlCaptionHandler')]
    procedure ControlOptionCaptionMember()
    begin
        Report.RunModal(Report::"NB RV Report");
    end;

    [Test]
    [HandlerFunctions('RefusedEntryHandler')]
    procedure RefusedOptionOrdinal()
    begin
        Report.RunModal(Report::"NB RV Report");
    end;

    [Test]
    [HandlerFunctions('NotEditableHandler')]
    procedure NotEditableField()
    begin
        Report.RunModal(Report::"NB RV Report");
    end;

    [Test]
    [HandlerFunctions('StoreHandler')]
    procedure SavedAfterAProcedureCall()
    var
        Stored: Report "NB RV Stored";
        Again: Report "NB RV Stored";
    begin
        Stored.RunModal();
        Again.Touch();
        Again.UseRequestPage(false);
        Again.Run();
        CheckSeen('7|CD');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure ParametersTextRunsBack()
    var
        Text: Text;
    begin
        Text := Report.RunRequestPage(Report::"NB RV Stored");
        Report.Execute(Report::"NB RV Stored", Text);
        CheckSeen('7|CD');
    end;

    // The section variable of a stored report comes back when the parameters text opens the page again.
    [Test]
    [HandlerFunctions('ReopenHandler')]
    procedure SectionVariableComesBackOnReopen()
    var
        Text: Text;
    begin
        Reopened := false;
        Text := Report.RunRequestPage(Report::"NB RV Stored");
        Reopened := true;
        Report.RunRequestPage(Report::"NB RV Stored", Text);
    end;

    local procedure CheckSeen(Expected: Text)
    var
        Seen: Record "NB RV Seen";
    begin
        Seen.Get(1);
        if Seen.Txt <> Expected then
            Error('seen %1', Seen.Txt);
    end;

    var
        Reopened: Boolean;

    [RequestPageHandler]
    procedure ReopenHandler(var RP: TestRequestPage "NB RV Stored")
    begin
        if not Reopened then
            RP.SectionCode.SetValue('ab')
        else
            if RP.SectionCode.Value <> 'AB' then
                Error('value %1', RP.SectionCode.Value);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure CodeCaseHandler(var RP: TestRequestPage "NB RV Report")
    begin
        RP.CapCode.SetValue('abc');
        asserterror RP.CapCode.AssertEquals('abc');
    end;

    [RequestPageHandler]
    procedure DecimalHandler(var RP: TestRequestPage "NB RV Report")
    begin
        RP.FieldDec.SetValue(1.23456);
        if RP.FieldDec.Value <> '1.23' then
            Error('value %1', RP.FieldDec.Value);
    end;

    [RequestPageHandler]
    procedure FieldCaptionHandler(var RP: TestRequestPage "NB RV Report")
    begin
        RP.FieldOpt.SetValue('Beta');
        if RP.FieldOpt.Value <> 'Beta' then
            Error('value %1', RP.FieldOpt.Value);
    end;

    [RequestPageHandler]
    procedure ControlCaptionHandler(var RP: TestRequestPage "NB RV Report")
    begin
        asserterror RP.CapOpt.SetValue('Beta');
        // An accepted entry takes the refused one away, so that the page closes.
        RP.CapOpt.SetValue('Uno');
    end;

    [RequestPageHandler]
    procedure RefusedEntryHandler(var RP: TestRequestPage "NB RV Report")
    begin
        RP.PlainOpt.SetValue('Beta');
        asserterror RP.PlainOpt.SetValue('Tres');
        RP.PlainOpt.AssertEquals('1');
        RP.PlainOpt.SetValue('Beta');
    end;

    [RequestPageHandler]
    procedure NotEditableHandler(var RP: TestRequestPage "NB RV Report")
    begin
        RP.NotEditable.SetValue(1);
    end;

    [RequestPageHandler]
    procedure StoreHandler(var RP: TestRequestPage "NB RV Stored")
    begin
        RP.FieldNum.SetValue(7);
        RP.SectionCode.SetValue('ab');
        RP.FieldCd.SetValue('cd');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure RequestHandler(var RP: TestRequestPage "NB RV Stored")
    begin
        RP.FieldNum.SetValue(7);
        RP.SectionCode.SetValue('ab');
        RP.FieldCd.SetValue('cd');
        RP.OK().Invoke();
    end;
}
