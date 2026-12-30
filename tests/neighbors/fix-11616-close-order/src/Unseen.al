// Two instances of one part page. The order is flagged only when the part's close code can tell them apart.
page 78736 "NPC Unseen Part"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Unseen Log";
    begin
        Log.Add('u.q;');
        exit(true);
    end;
}

// No condition: the allow list takes straight statements only.
codeunit 78717 "NPC Unseen Log"
{
    SingleInstance = true;

    var
        Trace: Text;

    procedure Add(Entry: Text)
    begin
        Trace += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Trace;
        Trace := '';
    end;
}

page 78737 "NPC Unseen Host"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            part(A; "NPC Unseen Part") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            part(B; "NPC Unseen Part") { ApplicationArea = All; SubPageView = where(Id = const(7)); }
        }
    }
}

page 78738 "NPC Seen Part"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Log";
    begin
        Log.Note(Format(Rec.Id));
        exit(true);
    end;
}

page 78739 "NPC Seen Host"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            part(A; "NPC Seen Part") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            part(B; "NPC Seen Part") { ApplicationArea = All; SubPageView = where(Id = const(7)); }
        }
    }
}

codeunit 78716 "NPC Unseen Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NPC Log";

    [Test]
    procedure TwoInstances_CloseCodeCannotTellThemApart()
    var
        P: TestPage "NPC Unseen Host";
        UnseenLog: Codeunit "NPC Unseen Log";
        Trace: Text;
    begin
        TwoRows();
        UnseenLog.Take();
        P.OpenEdit();
        P.Close();
        Trace := UnseenLog.Take();
        if Trace <> 'u.q;u.q;' then
            Error('expected [u.q;u.q;] but was [%1]', Trace);
    end;

    [Test]
    procedure TwoInstances_CloseCodeReadsRec()
    var
        P: TestPage "NPC Seen Host";
    begin
        TwoRows();
        P.OpenEdit();
        P.Close();
        Log.Check('7|5');
    end;

    local procedure TwoRows()
    var
        Row: Record "NPC Row";
    begin
        Log.Start('');
        Row.DeleteAll();
        Row.Id := 5;
        Row.Insert();
        Row.Id := 7;
        Row.Insert();
    end;
}
