table 62900 "R6 Action Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
page 62900 "R6 Action List"
{
    PageType = List;
    SourceTable = "R6 Action Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(ToLookup)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.LookupMode(true);
                end;
            }
        }
    }
}
codeunit 62900 "R6 Action Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('HandleR6')]
    procedure LookupModeSetByAPageAction()
    var
        Row: Record "R6 Action Row";
    begin
        Row.DeleteAll();
        Row.Code := 'A';
        Row.Insert();
        Commit();
        Page.RunModal(Page::"R6 Action List", Row);
    end;

    [ModalPageHandler]
    procedure HandleR6(var P: TestPage "R6 Action List")
    var
        B: Boolean;
    begin
        P.ToLookup.Invoke();
        B := P.OK().Enabled();
    end;
}
