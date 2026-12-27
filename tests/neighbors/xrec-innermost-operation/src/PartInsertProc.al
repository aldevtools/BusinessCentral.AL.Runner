// Rec.ExtProc() in the insert triggers of an extension on a linked list part (xrec-ext-triggers-part-caller).
table 50151 "XPI Head" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50152 "XPI Line" { fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Qty; Integer) { } } keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } key(Q; Qty) { } } }
codeunit 50153 "XPI Log" { SingleInstance = true; var Log: Text; Site: Text; W: Text; procedure Set(S: Text; What: Text) begin Site := S; W := What; Log := ''; end; procedure At(S: Text): Boolean begin exit(Site = S); end; procedure Ask(): Text begin exit(W); end; procedure Add(V: Text) begin Log += V + ';'; end; procedure Take(): Text var R: Text; begin R := Log; Log := ''; exit(R); end; }
codeunit 50158 "XPI Help" { procedure NameOf(L: Record "XPI Line"): Text begin exit(Format(L.Qty)); end; procedure NameByRef(var L: Record "XPI Line"): Text begin exit(Format(L.Qty)); end; }
tableextension 50154 "XPI Line Ext" extends "XPI Line"
{
    fields { field(50151; "XPI Check"; Integer) { trigger OnValidate() var Log: Codeunit "XPI Log"; begin Log.Add('V ' + Rec.ExtAsk('name')); end; } }
    procedure ExtAsk(What: Text): Text
    var L: Record "XPI Line"; RR: RecordRef; Help: Codeunit "XPI Help";
    begin
        case What of
            'name': begin exit(Format(xRec.Qty)); end;
            'format': begin exit(Format(xRec)); end;
            'filters': begin exit('<' + xRec.GetFilters() + '>'); end;
            'filter': begin exit('<' + xRec.GetFilter("Doc No.") + '>'); end;
            'position': begin exit(xRec.GetPosition(false)); end;
            'view': begin exit(xRec.GetView(false)); end;
            'key': begin exit(xRec.CurrentKey()); end;
            'asc': begin exit(Format(xRec.Ascending())); end;
            'count': begin exit(Format(xRec.Count())); end;
            'empty': begin exit(Format(xRec.IsEmpty())); end;
            'temp': begin exit(Format(xRec.IsTemporary())); end;
            'group': begin exit(Format(xRec.FilterGroup())); end;
            'tcap': begin exit(xRec.TableCaption()); end;
            'fcap': begin exit(xRec.FieldCaption(Qty)); end;
            'fno': begin exit(Format(xRec.FieldNo(Qty))); end;
            'recid': begin exit(Format(xRec.RecordId())); end;
            'copyassign': begin L := xRec; exit(Format(L.Qty)); end;
            'copycopy': begin L.Copy(xRec); exit(Format(L.Qty) + '<' + L.GetFilters() + '>'); end;
            'transfer': begin L.TransferFields(xRec); exit(Format(L.Qty)); end;
            'find': begin exit(Format(xRec.Find('='))); end;
            'recref': begin RR.GetTable(xRec); exit(Format(RR.Field(3).Value())); end;
            'value': begin exit(Help.NameOf(xRec)); end;
            'byref': begin exit(Help.NameByRef(xRec)); end;
            'write': begin xRec.Qty := 7; exit(Format(xRec.Qty)); end;
            'validate': begin xRec.Validate(Qty, 7); exit(Format(xRec.Qty)); end;
            'setrange': begin xRec.SetRange(Qty, 7); exit(xRec.GetFilters()); end;
            'setkey': begin xRec.SetCurrentKey(Qty); exit(xRec.CurrentKey()); end;
            'reset': begin xRec.Reset(); exit('<' + xRec.GetFilters() + '>'); end;
            'init': begin xRec.Init(); exit(Format(xRec.Qty)); end;
            'eq': begin if xRec.Qty = Rec.Qty then exit('same'); exit('other'); end;
        end;
    end;
    trigger OnBeforeInsert() var Log: Codeunit "XPI Log"; begin if Log.At('before') then begin Log.Add('p ' + Rec.ExtAsk(Log.Ask())); Log.Add('q ' + Rec.ExtAsk('name')); Log.Add('t ' + Format(xRec.Qty)); end; end;
    trigger OnInsert() var Log: Codeunit "XPI Log"; begin if Log.At('nested') then Rec.Validate("XPI Check", 1); if Log.At('insert') then begin Log.Add('p ' + Rec.ExtAsk(Log.Ask())); Log.Add('q ' + Rec.ExtAsk('name')); Log.Add('t ' + Format(xRec.Qty)); end; end;
    trigger OnAfterInsert() var Log: Codeunit "XPI Log"; begin if Log.At('after') then begin Log.Add('p ' + Rec.ExtAsk(Log.Ask())); Log.Add('q ' + Rec.ExtAsk('name')); Log.Add('t ' + Format(xRec.Qty)); end; end;
}
page 50155 "XPI Lines"
{
    PageType = ListPart; SourceTable = "XPI Line"; AutoSplitKey = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}
page 50156 "XPI Doc"
{
    PageType = Card; SourceTable = "XPI Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "XPI Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 50157 "XPI Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var Log: Codeunit "XPI Log";
    local procedure Lines(S: Text; W: Text)
    var Head: Record "XPI Head"; Line: Record "XPI Line"; Doc: TestPage "XPI Doc"; I: Integer;
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Log.Set(S, W);
        Doc.OpenEdit(); Doc.GoToRecord(Head);
        for I := 1 to 2 do begin Doc.Lines.New(); Doc.Lines.Qty.SetValue(40 + I); end;
        Doc.Close();
        Error('GOT %1', Log.Take());
    end;
    [Test] procedure before_name() begin Lines('before', 'name'); end;
    [Test] procedure insert_name() begin Lines('insert', 'name'); end;
    [Test] procedure insert_format() begin Lines('insert', 'format'); end;
    [Test] procedure insert_filters() begin Lines('insert', 'filters'); end;
    [Test] procedure insert_copyassign() begin Lines('insert', 'copyassign'); end;
    [Test] procedure insert_value() begin Lines('insert', 'value'); end;
    [Test] procedure insert_write() begin Lines('insert', 'write'); end;
    [Test] procedure nested_validate_name() begin Lines('nested', 'name'); end;
    [Test] procedure after_name() begin Lines('after', 'name'); end;
}
