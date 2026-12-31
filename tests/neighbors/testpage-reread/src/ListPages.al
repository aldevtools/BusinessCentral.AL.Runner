// A list whose row another page's action or a mode switch reads again, with its close triggers in the log.
page 50211 "RN List"
{
    PageType = List;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('Z');
    end;
}
