page 78993 "NBZ GCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('G:' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('C:' + Rec."Code");
    end;
}

page 78994 "NBZ PartList"
{
    PageType = List;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
            part(Sub; "NBZ Part") { ApplicationArea = All; }
        }
    }
}

codeunit 78992 "NBZ Row Gone Data"
{
    procedure Rows(Codes: Text)
    var
        Row: Record "NBZ Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do begin
            Row."Code" := CopyStr(C, 1, 10);
            Row.Descr := CopyStr(LowerCase(C), 1, 30);
            Row.Insert();
        end;
        Commit();
        ClearLastError();
    end;

    procedure Remove(var Row: Record "NBZ Row"; At: Text; NewKey: Text)
    begin
        Row.Get(At);
        case NewKey of
            '':
                Row.Delete();
            At:
                ; // the row stays
            else
                Row.Rename(NewKey);
        end;
        Commit();
    end;
}
