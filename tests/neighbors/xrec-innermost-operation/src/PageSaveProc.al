// Rec.ExtProc() in the modify triggers of an extension while a card, a list or a linked list part saves a row.
table 50160 "XPS Head" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50161 "XPS Line" { fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Qty; Integer) { } } keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } } }
codeunit 50162 "XPS Log" { SingleInstance = true; var Log: Text; Ask: Text; procedure Start(A: Text) begin Ask := A; Log := ''; end; procedure Asks(A: Text): Boolean begin exit(Ask = A); end; procedure Add(V: Text) begin Log += V + ';'; end; procedure Dump(): Text begin exit(Log); end; }
codeunit 50163 "XPS Caller" { procedure Call(var L: Record "XPS Line"): Text begin exit(L.ExtProc()); end; }
tableextension 50164 "XPS Line Ext" extends "XPS Line"
{
    fields
    {
        field(50160; "XPS Check"; Integer) { trigger OnValidate() var Log: Codeunit "XPS Log"; begin if Log.Asks('nested') then Log.Add('V ' + Rec.ExtProc()); if Log.Asks('nestedrewrite') then Rec.Rewrite(); end; }
    }
    procedure ExtProc(): Text begin exit(Format(xRec.Qty)); end;
    procedure Rewrite() begin xRec.Qty := 9; end;
    procedure Own(): Text begin exit(Rec.ExtProc()); end;
    trigger OnBeforeModify() var Log: Codeunit "XPS Log"; begin Log.Add('BM ' + Format(xRec.Qty) + ' ' + Read()); end;
    trigger OnModify() var Log: Codeunit "XPS Log"; begin Log.Add('OM ' + Format(xRec.Qty) + ' ' + Read()); end;
    trigger OnAfterModify() var Log: Codeunit "XPS Log"; begin Log.Add('AM ' + Format(xRec.Qty) + ' ' + Read()); end;
    local procedure Read(): Text
    var Log: Codeunit "XPS Log"; Caller: Codeunit "XPS Caller";
    begin
        if Log.Asks('rec') then exit(Rec.ExtProc());
        if Log.Asks('own') then exit(Own());
        if Log.Asks('codeunit') then exit(Caller.Call(Rec));
        if Log.Asks('rewrite') then begin Rec.Rewrite(); exit(Format(xRec.Qty)); end;
        if Log.Asks('nested') then begin Rec.Validate("XPS Check", 1); exit(Format(xRec.Qty)); end;
        if Log.Asks('nestedrewrite') then begin Rec.Validate("XPS Check", 1); exit(Format(xRec.Qty)); end;
        exit('-');
    end;
}
page 50165 "XPS Card" { PageType = Card; SourceTable = "XPS Line"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
page 50166 "XPS List" { PageType = List; SourceTable = "XPS Line"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } } }
page 50167 "XPS Lines" { PageType = ListPart; SourceTable = "XPS Line"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } } }
page 50168 "XPS Doc" { PageType = Card; SourceTable = "XPS Head"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "XPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } } }
codeunit 50169 "XPS Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    local procedure Save(On: Text; Ask: Text; Want: Text)
    var Head: Record "XPS Head"; Line: Record "XPS Line"; Card: TestPage "XPS Card"; List: TestPage "XPS List"; Doc: TestPage "XPS Doc"; Log: Codeunit "XPS Log"; Got: Text;
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 1; Line.Qty := 5; Line.Insert();
        Log.Start(Ask);
        case On of
            'card': begin Card.OpenEdit(); Card.GoToRecord(Line); Card.Qty.SetValue(7); Card.Close(); end;
            'list': begin List.OpenEdit(); List.GoToRecord(Line); List.Qty.SetValue(7); List.Close(); end;
            'part': begin Doc.OpenEdit(); Doc.GoToRecord(Head); Doc.Lines.First(); Doc.Lines.Qty.SetValue(7); Doc.Close(); end;
        end;
        Got := Log.Dump();
        if Got <> Want then Error('GOT %1', Got);
    end;
    [Test] procedure CardRec() begin Save('card', 'rec', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure ListRec() begin Save('list', 'rec', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure PartRec() begin Save('part', 'rec', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardOwn() begin Save('card', 'own', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardTriggerAlone() begin Save('card', '', 'BM 5 -;OM 5 -;AM 5 -;'); end;
    [Test] procedure ListTriggerAlone() begin Save('list', '', 'BM 5 -;OM 5 -;AM 5 -;'); end;
    [Test] procedure PartTriggerAlone() begin Save('part', '', 'BM 5 -;OM 5 -;AM 5 -;'); end;
    [Test] procedure CardRewrite() begin Save('card', 'rewrite', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardNestedValidate() begin Save('card', 'nested', 'V 5;BM 5 5;V 5;OM 5 5;V 5;AM 5 5;'); end;
    [Test] procedure CardNestedRewrite() begin Save('card', 'nestedrewrite', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardCodeunit() begin Save('card', 'codeunit', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure PartCodeunit() begin Save('part', 'codeunit', 'BM 5 5;OM 5 5;AM 5 5;'); end;
}
