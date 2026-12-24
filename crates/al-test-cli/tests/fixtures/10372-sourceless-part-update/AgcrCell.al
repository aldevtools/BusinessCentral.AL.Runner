// Pages 62458, 62462 and codeunit 62468 of the corpus probe testpage/parts/NoSrcPartOwnUpdatePages.al (a triggered part cell).
page 62458 "TP NSU AGCR Part"
{
    PageType = CardPart;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(MsgText; MessageText) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('PartAGCR');
    end;

    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        Log.Add('PartSet');
        CurrPage.Update(false);
        Log.Add('PartUpdated');
    end;

    var
        Log: Codeunit "TP NSU Log";
        MessageText: Text;
}

page 62462 "TP NSU AGCR Host"
{
    PageType = List;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "TP NSU AGCR Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMsg)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('Action');
                    CurrPage.MessagePart.Page.SetMessage(Rec."Text Field");
                    Log.Add('ActionEnd');
                end;
            }
        }
    }

    var
        Log: Codeunit "TP NSU Log";
}

codeunit 62468 "TP NSU Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Reset()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

