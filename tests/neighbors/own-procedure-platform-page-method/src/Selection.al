// No own procedure: the platform SetSelectionFilter into xRec, a local and a temporary local of the page's table. The
// expected texts are main's answers, which this pull request keeps. BC leaves the handed record's key and puts the
// filter on Rec when xRec is handed in (issues 10913 and 12113).

page 50117 "NB12339 Platform Selection"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
        }
    }
}

pageextension 50117 "NB12339 Platform Sel Ext" extends "NB12339 Platform Selection"
{
    actions
    {
        addlast(Processing)
        {
            action(IntoXRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.SetSelectionFilter(xRec);
                    Log.Add(StrSubstNo('%1/%2|%3/%4', xRec.PK, xRec.GetFilters(), Rec.PK, Rec.GetFilters()));
                end;
            }
            action(IntoLocal)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NB12339 Row";
                begin
                    Row.PK := 7;
                    CurrPage.SetSelectionFilter(Row);
                    Log.Add(StrSubstNo('%1/%2', Row.PK, Row.GetFilters()));
                end;
            }
            action(IntoTemporary)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NB12339 Row" temporary;
                begin
                    Row.PK := 7;
                    CurrPage.SetSelectionFilter(Row);
                    Log.Add(StrSubstNo('%1/%2', Row.PK, Row.GetFilters()));
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";
}

codeunit 50123 "NB12339 Selection Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB12339 Log";

    [Test]
    procedure Platform_SetSelectionFilter_IntoXRec()
    var
        Page_: TestPage "NB12339 Platform Selection";
    begin
        Prepare();
        Page_.OpenView();
        Page_.IntoXRec.Invoke();
        Check(Log.Take(), '1/|1/');
    end;

    [Test]
    procedure Platform_SetSelectionFilter_IntoLocal()
    var
        Page_: TestPage "NB12339 Platform Selection";
    begin
        Prepare();
        Page_.OpenView();
        Page_.IntoLocal.Invoke();
        Check(Log.Take(), '1/PK: 1');
    end;

    [Test]
    procedure Platform_SetSelectionFilter_IntoTemporary()
    var
        Page_: TestPage "NB12339 Platform Selection";
    begin
        Prepare();
        Page_.OpenView();
        Page_.IntoTemporary.Invoke();
        Check(Log.Take(), '1/PK: 1');
    end;

    local procedure Prepare()
    var
        Row: Record "NB12339 Row";
    begin
        Row.DeleteAll();
        Row.PK := 1;
        Row.Insert();
        Log.Take();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got [%1] expected [%2]', Actual, Expected);
    end;
}
