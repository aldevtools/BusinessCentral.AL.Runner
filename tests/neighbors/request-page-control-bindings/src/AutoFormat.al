// Review round 2: AutoFormat of the table field does not act on a request page record field control; the control's own does.
table 77178 "NB AF Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { AutoFormatType = 2; }
        field(3; Custom; Decimal) { AutoFormatType = 10; AutoFormatExpression = '<Precision,3:3><Standard Format,0>'; }
        field(4; Plain; Decimal) { }
    }
    keys { key(PK; Id) { } }
}

report 77179 "NB AF Report"
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(TableType2; Setup.Amount) { ApplicationArea = All; }
                field(TableType10; Setup.Custom) { ApplicationArea = All; }
                field(ControlType2; Setup.Plain) { ApplicationArea = All; AutoFormatType = 2; }
            }
        }

        trigger OnOpenPage()
        begin
            Setup.Amount := 1.23456;
            Setup.Custom := 1.23456;
            Setup.Plain := 1.23456;
        end;
    }

    var
        Setup: Record "NB AF Setup";
}

codeunit 77180 "NB AF Tests"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got %1, wanted %2', Actual, Wanted);
    end;

    [Test] [HandlerFunctions('TableType2Handler')] procedure TableAutoFormatType() begin Report.Run(Report::"NB AF Report"); end;
    [Test] [HandlerFunctions('TableType10Handler')] procedure TableAutoFormatExpression() begin Report.Run(Report::"NB AF Report"); end;
    [Test] [HandlerFunctions('ControlType2Handler')] procedure ControlAutoFormatType() begin Report.Run(Report::"NB AF Report"); end;

    [RequestPageHandler]
    procedure TableType2Handler(var P: TestRequestPage "NB AF Report")
    begin
        Expect(P.TableType2.Value(), '1.23');
    end;

    [RequestPageHandler]
    procedure TableType10Handler(var P: TestRequestPage "NB AF Report")
    begin
        Expect(P.TableType10.Value(), '1.23');
    end;

    [RequestPageHandler]
    procedure ControlType2Handler(var P: TestRequestPage "NB AF Report")
    begin
        Expect(P.ControlType2.Value(), '1.23456');
    end;
}
