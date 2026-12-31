enum 77390 "BERB Choice"
{
    value(0; " ") { Caption = ' '; }
    value(1; First) { Caption = 'First'; }
}

table 77390 "BERB Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Choice; Enum "BERB Choice") { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

report 77390 "BERB Report"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Own)
                {
                    field(OfRecord; Setup.Choice)
                    {
                        trigger OnValidate()
                        begin
                        end;
                    }
                }
            }
        }
    }

    var
        Setup: Record "BERB Setup";
        BaseVar: Enum "BERB Choice";
}

reportextension 77390 "BERB Extension" extends "BERB Report"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(Added; AddedVar) { ApplicationArea = All; }
                field(AddedNotBlank; NotBlankVar) { ApplicationArea = All; NotBlank = true; }
                field(AddedOverBase; BaseVar) { ApplicationArea = All; }
                field(AddedOverSectionVar; SectionVar) { ApplicationArea = All; }
            }
        }

        var
            SectionVar: Enum "BERB Choice";
    }

    var
        AddedVar: Enum "BERB Choice";
        NotBlankVar: Enum "BERB Choice";
}

codeunit 77390 "BERB Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('ExtensionControlHandler')]
    procedure ExtensionControl()
    begin
        Report.Run(Report::"BERB Report");
    end;

    [RequestPageHandler]
    procedure ExtensionControlHandler(var Page: TestRequestPage "BERB Report")
    begin
        Page.Added.SetValue(' ');
        if Page.Added.Value() <> ' ' then
            Error('%1', Page.Added.Value());
        Page.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ControlOverASectionVariableHandler')]
    procedure ControlOverASectionVariable()
    begin
        Report.Run(Report::"BERB Report");
    end;

    [RequestPageHandler]
    procedure ControlOverASectionVariableHandler(var Page: TestRequestPage "BERB Report")
    begin
        Page.AddedOverSectionVar.SetValue(' ');
        Page.OK().Invoke();
    end;
}

codeunit 77391 "BERB Refused Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('ControlWithNotBlankHandler')]
    procedure ControlWithNotBlank()
    begin
        Report.Run(Report::"BERB Report");
    end;

    [RequestPageHandler]
    procedure ControlWithNotBlankHandler(var Page: TestRequestPage "BERB Report")
    begin
        Page.AddedNotBlank.SetValue(' ');
        if Page.AddedNotBlank.Value() <> ' ' then
            Error('%1', Page.AddedNotBlank.Value());
        Page.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ControlOverABaseVariableHandler')]
    procedure ControlOverABaseVariable()
    begin
        Report.Run(Report::"BERB Report");
    end;

    [RequestPageHandler]
    procedure ControlOverABaseVariableHandler(var Page: TestRequestPage "BERB Report")
    begin
        Page.AddedOverBase.SetValue(' ');
        if Page.AddedOverBase.Value() <> ' ' then
            Error('%1', Page.AddedOverBase.Value());
        Page.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('FieldOfARecordHandler')]
    procedure FieldOfARecord()
    begin
        Report.Run(Report::"BERB Report");
    end;

    [RequestPageHandler]
    procedure FieldOfARecordHandler(var Page: TestRequestPage "BERB Report")
    begin
        Page.OfRecord.SetValue(' ');
        if Page.OfRecord.Value() <> ' ' then
            Error('%1', Page.OfRecord.Value());
        Page.OK().Invoke();
    end;
}
