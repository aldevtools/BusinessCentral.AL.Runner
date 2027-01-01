// The card "GV Asks" without a subscriber of its close events.
page 93578 "GV Asks Quiet"
{
    PageType = Card;
    SourceTable = "GV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        T.Add('q ' + Format(CloseAction));
        exit(true);
    end;

    var
        T: Codeunit "GV Trace";
}
