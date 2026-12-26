// An insert or delete trigger whose own xRec the runner does not serve: the call of each row is the one in the name's first part.
// The second part is the trigger (OI: the table's OnInsert, AI: the extension's OnAfterInsert, BI: its OnBeforeInsert, BD: its
// OnBeforeDelete, OD: the table's OnDelete), the third the reader (P: a procedure on Rec, CP: a codeunit calls it, V: a Validate,
// CV: a codeunit validates). The expected values are BC's (assumption xrec-innermost-operation) except in the Page rows.
codeunit 50130 "XN Uc Mode"
{
    SingleInstance = true;
    var Where: Text; Reader: Text; Log: Text; Touched: Boolean;
    procedure Start(T: Text; R: Text; Touch: Boolean) begin Where := T; Reader := R; Touched := Touch; Log := ''; end;
    procedure At(T: Text): Boolean begin exit(Where = T); end;
    procedure How(): Text begin exit(Reader); end;
    procedure Touch(): Boolean begin exit(Touched); end;
    procedure Note(V: Integer) begin Log += Format(V) + ';'; end;
    procedure Take(): Text begin exit(Log); end;
}
table 50131 "XN Uc Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Mirror; Integer) { trigger OnValidate() var Mode: Codeunit "XN Uc Mode"; begin Mode.Note(xRec.Serial); end; }
        field(4; Twice; Integer) { trigger OnValidate() begin Rec.Serial += 1000; Rec.Validate(Mirror, 5); end; }
        field(5; Call; Integer) { trigger OnValidate() begin Rec.Serial += 1000; Rec.Proc(); end; }
    }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Proc() var Mode: Codeunit "XN Uc Mode"; begin Mode.Note(xRec.Serial); end;
    procedure ProcValidate() begin Rec.Validate(Mirror, 5); end;
    procedure OwnValidate() begin Rec.Validate(Mirror, 5); end;
    procedure OwnProc() begin Rec.Proc(); end;
    trigger OnInsert()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('OI') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
    trigger OnDelete()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('OD') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
}
tableextension 50132 "XN Uc Row Ext" extends "XN Uc Row"
{
    trigger OnBeforeInsert()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if Mode.Touch() then if Rec.IsEmpty() then;
        if not Mode.At('BI') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
    trigger OnInsert()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('EI') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
    trigger OnAfterInsert()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('AI') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
    trigger OnBeforeDelete()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if Mode.Touch() then if Rec.IsEmpty() then;
        if not Mode.At('BD') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
    trigger OnDelete()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('ED') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
    trigger OnAfterDelete()
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('AD') then exit;
        Rec.Serial += 100;
        case Mode.How() of
            'V': Rec.Validate(Mirror, 5);
            'P': Rec.Proc();
            'PV': Rec.ProcValidate();
            'UV': OwnValidate();
            'UP': OwnProc();
            'CP': Via.Proc(Rec);
            'CV': Via.Validate(Rec);
            'VV': Rec.Validate(Twice, 5);
            'VP': Rec.Validate(Call, 5);
        end;
    end;
}
codeunit 50133 "XN Uc Via"
{
    procedure Proc(var R: Record "XN Uc Row") begin R.Proc(); end;
    procedure Validate(var R: Record "XN Uc Row") begin R.Validate(Mirror, 5); end;
}
table 50134 "XN Uc Host"
{
    fields { field(1; Id; Integer) { } }
    trigger OnInsert() var Row: Record "XN Uc Row"; begin Row.Id := 1; Row.Serial := 42; Row.Insert(true); end;
    trigger OnDelete() var Row: Record "XN Uc Row"; begin Row.Get(1); Row.Delete(true); end;
}
page 50135 "XN Uc Card"
{
    PageType = Card; SourceTable = "XN Uc Row"; DelayedInsert = true;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } field(Serial; Rec.Serial) { ApplicationArea = All; } } }
}
codeunit 50136 "XN Uc Do"
{
    [TryFunction] procedure TryInsert(var R: Record "XN Uc Row") begin R.Insert(true); end;
    [TryFunction] procedure TryDelete(var R: Record "XN Uc Row") begin R.Delete(true); end;
    [TryFunction] procedure TryDeleteAll(var R: Record "XN Uc Row") begin R.DeleteAll(true); end;
    procedure Go(Fact: Text; Insert: Boolean)
    var Row: Record "XN Uc Row"; Other: Record "XN Uc Row"; Ref: RecordRef; Card: TestPage "XN Uc Card"; C: Record Company;
    begin
        Row.Id := 1; Row.Serial := 42;
        if not Insert then begin Row.Insert(); Row.Get(1); end;
        case Fact of
            'Mark': Row.Mark(true);
            'Group': begin Row.FilterGroup(2); Row.SetRange(Serial, 1, 99); Row.FilterGroup(0); end;
            'Key': Row.SetCurrentKey(Serial);
            'Desc': Row.Ascending(false);
        end;
        case Fact of
            'TryCompany', 'Company': begin
                if not C.Get('XN Other') then begin C.Name := 'XN Other'; C.Insert(); end;
                Row.ChangeCompany('XN Other');
                Row.DeleteAll();
            end;
            'TryLoad', 'Load': begin
                Row.SetLoadFields(Id); Row.Get(1); Other.Get(1); Other.Serial := 9; Other.Modify(); Row.Serial := 42;
            end;
        end;
        case Fact of
            'Company': Row.Insert(true);
            'Load': Row.Delete(true);
            'TryCompany': TryInsert(Row);
            'TryLoad': TryDelete(Row);
            'Try': if Insert then TryInsert(Row) else TryDelete(Row);
            'TryAll': TryDeleteAll(Row);
            'Ref': begin Ref.GetTable(Row); if Insert then Ref.Insert(true) else Ref.Delete(true); end;
            'RefAll': begin Ref.GetTable(Row); Ref.DeleteAll(true); end;
            'Page': begin Card.OpenNew(); Card.Id.SetValue(1); Card.Serial.SetValue(42); Card.Close(); end;
            else if Insert then Row.Insert(true) else Row.Delete(true);
        end;
    end;
}
codeunit 50137 "XN Uc Tests"
{
    Subtype = Test;
    [Test] procedure Try_OI_P() begin Check('Try', 'OI', 'P', true, '42;'); end;
    [Test] procedure Try_OI_V() begin Check('Try', 'OI', 'V', true, '42;'); end;
    [Test] procedure Try_AI_V() begin Check('Try', 'AI', 'V', true, '42;'); end;
    [Test] procedure Try_BD_V() begin Check('Try', 'BD', 'V', false, '42;'); end;
    [Test] procedure Try_OD_CP() begin Check('Try', 'OD', 'CP', false, '42;'); end;
    [Test] procedure Ref_OI_P() begin Check('Ref', 'OI', 'P', true, '42;'); end;
    [Test] procedure Ref_OI_V() begin Check('Ref', 'OI', 'V', true, '42;'); end;
    [Test] procedure Ref_AI_V() begin Check('Ref', 'AI', 'V', true, '42;'); end;
    [Test] procedure Ref_BD_V() begin Check('Ref', 'BD', 'V', false, '42;'); end;
    [Test] procedure Ref_OD_CP() begin Check('Ref', 'OD', 'CP', false, '42;'); end;
    [Test] procedure Mark_OI_P() begin Check('Mark', 'OI', 'P', true, '42;'); end;
    [Test] procedure Mark_OI_V() begin Check('Mark', 'OI', 'V', true, '42;'); end;
    [Test] procedure Mark_AI_V() begin Check('Mark', 'AI', 'V', true, '42;'); end;
    [Test] procedure Mark_BD_V() begin Check('Mark', 'BD', 'V', false, '42;'); end;
    [Test] procedure Mark_OD_CP() begin Check('Mark', 'OD', 'CP', false, '42;'); end;
    [Test] procedure Group_OI_P() begin Check('Group', 'OI', 'P', true, '42;'); end;
    [Test] procedure Group_OI_V() begin Check('Group', 'OI', 'V', true, '42;'); end;
    [Test] procedure Group_AI_V() begin Check('Group', 'AI', 'V', true, '42;'); end;
    [Test] procedure Group_BD_V() begin Check('Group', 'BD', 'V', false, '42;'); end;
    [Test] procedure Group_OD_CP() begin Check('Group', 'OD', 'CP', false, '42;'); end;
    [Test] procedure Key_OI_P() begin Check('Key', 'OI', 'P', true, '42;'); end;
    [Test] procedure Key_OI_V() begin Check('Key', 'OI', 'V', true, '42;'); end;
    [Test] procedure Key_AI_V() begin Check('Key', 'AI', 'V', true, '42;'); end;
    [Test] procedure Key_BD_V() begin Check('Key', 'BD', 'V', false, '42;'); end;
    [Test] procedure Key_OD_CP() begin Check('Key', 'OD', 'CP', false, '42;'); end;
    [Test] procedure Touch_OI_P() begin Check('Touch', 'OI', 'P', true, '42;'); end;
    [Test] procedure Touch_OI_V() begin Check('Touch', 'OI', 'V', true, '42;'); end;
    [Test] procedure Touch_AI_V() begin Check('Touch', 'AI', 'V', true, '42;'); end;
    [Test] procedure Touch_BD_V() begin Check('Touch', 'BD', 'V', false, '42;'); end;
    [Test] procedure Touch_OD_CP() begin Check('Touch', 'OD', 'CP', false, '42;'); end;
    [Test] procedure Desc_OI_P() begin Check('Desc', 'OI', 'P', true, '42;'); end;
    [Test] procedure Desc_OI_V() begin Check('Desc', 'OI', 'V', true, '42;'); end;
    [Test] procedure Desc_AI_V() begin Check('Desc', 'AI', 'V', true, '42;'); end;
    [Test] procedure Desc_BD_V() begin Check('Desc', 'BD', 'V', false, '42;'); end;
    [Test] procedure Desc_OD_CP() begin Check('Desc', 'OD', 'CP', false, '42;'); end;
    [Test] procedure TryAll_OD_P() begin Check('TryAll', 'OD', 'P', false, '42;'); end;
    [Test] procedure TryAll_BD_V() begin Check('TryAll', 'BD', 'V', false, '42;'); end;
    [Test] procedure RefAll_OD_P() begin Check('RefAll', 'OD', 'P', false, '42;'); end;
    [Test] procedure RefAll_BD_V() begin Check('RefAll', 'BD', 'V', false, '42;'); end;
    // A subscriber of an AL publisher's event that leaves out a parameter in the middle of the list: refused.
    [Test] procedure Publisher_SubscriberLeavesOutAMiddleParameter()
    var Row: Record "XN Uc Mid";
    begin
        Row.Id := 1; Row.Serial := 42; Row.Insert();
        Row.Serial := 7;
        Row.Validate(Published, 5);
        if Row.Seen <> 7 then Error('GOT %1', Row.Seen);
    end;
    local procedure Check(Fact: Text; T: Text; R: Text; Insert: Boolean; Expected: Text)
    var Mode: Codeunit "XN Uc Mode"; Doer: Codeunit "XN Uc Do"; Row: Record "XN Uc Row"; Host: Record "XN Uc Host"; Got: Text;
    begin
        Row.DeleteAll(); Host.DeleteAll();
        Mode.Start(T, R, Fact = 'Touch');
        Doer.Go(Fact, Insert);
        Got := Mode.Take();
        if Got <> Expected then Error('GOT %1', Got);
    end;
}

// The page rows stand alone, so that no refused test before them flags them on the main binary.
codeunit 50140 "XN Uc Page Tests"
{
    Subtype = Test;
    // An insert by a page keeps the value of the runner without this rule. BC reads 0 in every one of these but Page_BI_CV (142),
    // so OI_V and AI_V are wrong here; Page_BI_P is refused.
    [Test] procedure Page_OI_P() begin Check('Page', 'OI', 'P', true, '0;'); end;
    [Test] procedure Page_OI_V() begin Check('Page', 'OI', 'V', true, '142;'); end;
    [Test] procedure Page_AI_V() begin Check('Page', 'AI', 'V', true, '142;'); end;
    [Test] procedure Page_BI_CV() begin Check('Page', 'BI', 'CV', true, '142;'); end;
    [Test] procedure Page_BI_P() begin Check('Page', 'BI', 'P', true, '0;'); end;
    local procedure Check(Fact: Text; T: Text; R: Text; Insert: Boolean; Expected: Text)
    var Mode: Codeunit "XN Uc Mode"; Doer: Codeunit "XN Uc Do"; Row: Record "XN Uc Row"; Host: Record "XN Uc Host"; Got: Text;
    begin
        Row.DeleteAll(); Host.DeleteAll();
        Mode.Start(T, R, Fact = 'Touch');
        Doer.Go(Fact, Insert);
        Got := Mode.Take();
        if Got <> Expected then Error('GOT %1', Got);
    end;
}

table 50138 "XN Uc Mid"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Value; Integer) { }
        field(4; Seen; Integer) { }
        field(5; Published; Integer) { trigger OnValidate() var Pub: Codeunit "XN Uc Mid Sub"; Flag: Boolean; begin Pub.OnPublished(Rec, Flag, 1); end; }
    }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Proc() begin Rec.Seen := xRec.Serial; end;
}

codeunit 50139 "XN Uc Mid Sub"
{
    [IntegrationEvent(false, false)]
    procedure OnPublished(var Row: Record "XN Uc Mid"; var Flag: Boolean; FieldNo: Integer)
    begin
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XN Uc Mid Sub", OnPublished, '', false, false)]
    local procedure Published(var Row: Record "XN Uc Mid"; FieldNo: Integer)
    begin
        Row.Proc();
    end;
}

// A TryFunction around a statement with a second unmeasured fact has the answer of the statement outside it. The rows that
// main answers come first: after a row that main refuses, main flags every later one.
codeunit 50150 "XN Uc Try Tests"
{
    Subtype = Test;
    [Test] procedure Company_AI_V() begin Check('Company', 'AI', 'V', true); end;
    [Test] procedure TryCompany_AI_V() begin Check('TryCompany', 'AI', 'V', true); end;
    [Test] procedure Load_BD_V() begin Check('Load', 'BD', 'V', false); end;
    [Test] procedure TryLoad_BD_V() begin Check('TryLoad', 'BD', 'V', false); end;
    [Test] procedure Company_OI_P() begin Check('Company', 'OI', 'P', true); end;
    [Test] procedure TryCompany_OI_P() begin Check('TryCompany', 'OI', 'P', true); end;
    local procedure Check(Fact: Text; T: Text; R: Text; Insert: Boolean)
    var Mode: Codeunit "XN Uc Mode"; Doer: Codeunit "XN Uc Do"; Row: Record "XN Uc Row"; Got: Text;
    begin
        Row.DeleteAll();
        Mode.Start(T, R, false);
        Doer.Go(Fact, Insert);
        Got := Mode.Take();
        if Got <> '42;' then Error('GOT %1', Got);
    end;
}
