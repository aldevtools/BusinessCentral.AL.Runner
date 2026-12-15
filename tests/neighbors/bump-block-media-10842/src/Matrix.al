// Neighbor app of al-runner issue 10842, the matrix cells: the Media and MediaSet items a DeleteAll lets go of.
// Values are what BC 27.5, 28.5 and 29.0 produced (standalone probe, corpus PR 2262 Matrix_*).

table 50240 "NB MX Plain"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Grp; Integer) { }
        field(5; T; Time) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp) { }
        key(ByTime; T) { }
    }
}


table 50241 "NB MX Trig"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Grp; Integer) { }
        field(5; T; Time) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp) { }
        key(ByTime; T) { }
    }

    trigger OnDelete()
    begin
    end;
}


table 50244 "NB MX Body"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Grp; Integer) { }
        field(5; T; Time) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp) { }
        key(ByTime; T) { }
    }

    trigger OnDelete()
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        case Cfg.Mode() of
            'sr':
                Rec.SetRange(Id, Rec.Id);
            'obs':
                Cfg.LogRow(Rec.Id);
            'srobs':
                begin
                    Cfg.LogRow(Rec.Id);
                    Rec.SetRange(Id, Rec.Id);
                end;
        end;
    end;
}


table 50245 "NB MX BodySr"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Grp; Integer) { }
        field(5; T; Time) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp) { }
        key(ByTime; T) { }
    }

    trigger OnDelete()
    begin
        Rec.SetRange(Id, Rec.Id);
    end;
}


codeunit 50242 "NB MX Cfg"
{
    SingleInstance = true;

    var
        ModeText: Text;
        LogText: Text;
        Tracked: List of [Guid];
        TrackedPics: List of [Guid];

    procedure SetMode(NewMode: Text)
    begin
        ModeText := NewMode;
        LogText := '';
    end;

    procedure Mode(): Text
    begin
        exit(ModeText);
    end;

    procedure SetTracked(Items: List of [Guid]; Pics: List of [Guid])
    begin
        Tracked := Items;
        TrackedPics := Pics;
    end;

    procedure LogRow(Id: Integer)
    var
        TenantMedia: Record "Tenant Media";
        i: Integer;
        Present: Integer;
        PicsPresent: Integer;
    begin
        for i := 1 to TrackedPics.Count() do
            if TenantMedia.Get(TrackedPics.Get(i)) then
                PicsPresent += 1;
        for i := 1 to Tracked.Count() do
            if TenantMedia.Get(Tracked.Get(i)) then
                Present += 1;
        LogText += Format(Id) + ':' + Format(Present) + '/' + Format(PicsPresent) + ' ';
    end;

    procedure Log(): Text
    begin
        exit(LogText);
    end;
}


codeunit 50243 "NB MX Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mismatch: Text;
        Items: List of [Guid];
        ItemNames: List of [Text];
        PicIds: List of [Guid];
        State: List of [Text];
        FirstSet: Guid;

    local procedure PngIn(var TempBlob: Codeunit "Temp Blob"; var Ins: InStream)
    var
        Base64: Codeunit "Base64 Convert";
        Out: OutStream;
    begin
        Clear(TempBlob);
        TempBlob.CreateOutStream(Out);
        Base64.FromBase64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==', Out);
        TempBlob.CreateInStream(Ins);
    end;

    local procedure Kept() Result: Text
    var
        TenantMedia: Record "Tenant Media";
        i: Integer;
        S: Text;
        P: Text;
    begin
        for i := 1 to Items.Count() do
            if TenantMedia.Get(Items.Get(i)) then
                S += ItemNames.Get(i) + ',';
        for i := 1 to PicIds.Count() do
            if TenantMedia.Get(PicIds.Get(i)) then
                P += Format(i) + ',';
        Result := 'S[' + S + '] P[' + P + ']';
    end;

    local procedure StateText() Result: Text
    var
        s: Text;
    begin
        foreach s in State do
            Result += ' st(' + s + ')';
    end;

    local procedure LogText(): Text
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        if Cfg.Log() = '' then
            exit('');
        exit(' L[' + Cfg.Log() + ']');
    end;

    local procedure Eq(Name: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Mismatch += Name + ': want [' + Want + '] got [' + Got + '] ';
    end;

    local procedure Done()
    var
        Msg: Text;
    begin
        Msg := Mismatch;
        Mismatch := '';
        if Msg <> '' then
            Error(Msg);
    end;


    local procedure SeedP(Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean)
    var
        R: Record "NB MX Plain";
        TempBlob: Codeunit "Temp Blob";
        Cfg: Codeunit "NB MX Cfg";
        Ins: InStream;
        n: Integer;
        j: Integer;
        M: Text;
        Item: Guid;
    begin
        Cfg.SetMode('');
        R.DeleteAll();
        Clear(Items);
        Clear(ItemNames);
        Clear(PicIds);
        Clear(State);
        for n := 1 to Rows do begin
            R.Init();
            R.Id := n;
            case GrpMode of
                'd':
                    R.Grp := 100 - n;
                't':
                    R.Grp := 7;
                'p':
                    R.Grp := 7 + (n div 2);
            end;
            if Roll and (n = 2) then
                R.T := 235959.999T
            else
                R.T := 100000T + n * 1000;
            PngIn(TempBlob, Ins);
            R.Pic.ImportStream(Ins, 'pic');
            M := CopyStr(Mask, n, 1);
            if M = '1' then
                for j := 1 to K do begin
                    PngIn(TempBlob, Ins);
                    R.Pics.ImportStream(Ins, 'set');
                end;
            if M = 'E' then begin
                PngIn(TempBlob, Ins);
                R.Pics.ImportStream(Ins, 'set');
            end;
            R.Insert();
            PicIds.Add(R.Pic.MediaId());
            if M = '1' then
                for j := 1 to K do begin
                    Items.Add(R.Pics.Item(j));
                    ItemNames.Add(Format(n) + '.' + Format(j));
                end;
            if M = 'E' then begin
                Item := R.Pics.Item(1);
                Items.Add(Item);
                ItemNames.Add(Format(n) + '.e');
                R.Pics.Remove(Item);
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' null' + Format(IsNullGuid(R.Pics.MediaId())));
            end;
            if M = 'X' then begin
                R.Pics.Insert(Items.Get(1));
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' same' + Format(R.Pics.MediaId() = FirstSet));
            end;
            if n = 1 then
                FirstSet := R.Pics.MediaId();
        end;
    end;

    local procedure RunP(How: Text; Flt: Text; Ord: Text; Opt: Text)
    var
        R: Record "NB MX Plain";
    begin
        case Flt of
            'r23':
                R.SetRange(Id, 2, 3);
            'r12':
                R.SetRange(Id, 1, 2);
            'r1':
                R.SetRange(Id, 1);
            'or13':
                R.SetFilter(Id, '1|3');
            'g2r23':
                begin
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 3);
                    R.FilterGroup(0);
                end;
            'g2or13':
                begin
                    R.FilterGroup(2);
                    R.SetFilter(Id, '1|3');
                    R.FilterGroup(0);
                end;
            'and':
                begin
                    R.SetRange(Id, 1, 3);
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 4);
                    R.FilterGroup(0);
                end;
            'ne2':
                R.SetFilter(Id, '<>2');
        end;
        case Ord of
            'desc':
                R.Ascending(false);
            'grp':
                R.SetCurrentKey(Grp);
            'grpdesc':
                begin
                    R.SetCurrentKey(Grp);
                    R.Ascending(false);
                end;
            'time':
                R.SetCurrentKey(T);
            'timedesc':
                begin
                    R.SetCurrentKey(T);
                    R.Ascending(false);
                end;
        end;
        if Opt = 'load' then
            R.SetLoadFields(Id);
        case How of
            'da':
                R.DeleteAll();
            'dat':
                R.DeleteAll(true);
            'each':
                if R.FindSet() then
                    repeat
                        R.Delete();
                    until R.Next() = 0;
        end;
    end;

    local procedure LeftP(): Text
    var
        R: Record "NB MX Plain";
        Rest: Text;
    begin
        if R.FindSet() then
            repeat
                Rest += Format(R.Id) + '=' + Format(R.Pics.Count()) + ' ';
            until R.Next() = 0;
        exit(Rest);
    end;

    local procedure CellP(Name: Text; Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean; How: Text; Flt: Text; Ord: Text; Mode: Text; Opt: Text; Want: Text)
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        SeedP(Rows, K, Mask, GrpMode, Roll);
        Cfg.SetTracked(Items, PicIds);
        Cfg.SetMode(Mode);
        RunP(How, Flt, Ord, Opt);
        Eq(Name, Kept() + ' R[' + LeftP() + ']' + StateText() + LogText(), Want);
    end;

    local procedure SeedT(Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean)
    var
        R: Record "NB MX Trig";
        TempBlob: Codeunit "Temp Blob";
        Cfg: Codeunit "NB MX Cfg";
        Ins: InStream;
        n: Integer;
        j: Integer;
        M: Text;
        Item: Guid;
    begin
        Cfg.SetMode('');
        R.DeleteAll();
        Clear(Items);
        Clear(ItemNames);
        Clear(PicIds);
        Clear(State);
        for n := 1 to Rows do begin
            R.Init();
            R.Id := n;
            case GrpMode of
                'd':
                    R.Grp := 100 - n;
                't':
                    R.Grp := 7;
                'p':
                    R.Grp := 7 + (n div 2);
            end;
            if Roll and (n = 2) then
                R.T := 235959.999T
            else
                R.T := 100000T + n * 1000;
            PngIn(TempBlob, Ins);
            R.Pic.ImportStream(Ins, 'pic');
            M := CopyStr(Mask, n, 1);
            if M = '1' then
                for j := 1 to K do begin
                    PngIn(TempBlob, Ins);
                    R.Pics.ImportStream(Ins, 'set');
                end;
            if M = 'E' then begin
                PngIn(TempBlob, Ins);
                R.Pics.ImportStream(Ins, 'set');
            end;
            R.Insert();
            PicIds.Add(R.Pic.MediaId());
            if M = '1' then
                for j := 1 to K do begin
                    Items.Add(R.Pics.Item(j));
                    ItemNames.Add(Format(n) + '.' + Format(j));
                end;
            if M = 'E' then begin
                Item := R.Pics.Item(1);
                Items.Add(Item);
                ItemNames.Add(Format(n) + '.e');
                R.Pics.Remove(Item);
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' null' + Format(IsNullGuid(R.Pics.MediaId())));
            end;
            if M = 'X' then begin
                R.Pics.Insert(Items.Get(1));
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' same' + Format(R.Pics.MediaId() = FirstSet));
            end;
            if n = 1 then
                FirstSet := R.Pics.MediaId();
        end;
    end;

    local procedure RunT(How: Text; Flt: Text; Ord: Text; Opt: Text)
    var
        R: Record "NB MX Trig";
    begin
        case Flt of
            'r23':
                R.SetRange(Id, 2, 3);
            'r12':
                R.SetRange(Id, 1, 2);
            'r1':
                R.SetRange(Id, 1);
            'or13':
                R.SetFilter(Id, '1|3');
            'g2r23':
                begin
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 3);
                    R.FilterGroup(0);
                end;
            'g2or13':
                begin
                    R.FilterGroup(2);
                    R.SetFilter(Id, '1|3');
                    R.FilterGroup(0);
                end;
            'and':
                begin
                    R.SetRange(Id, 1, 3);
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 4);
                    R.FilterGroup(0);
                end;
            'ne2':
                R.SetFilter(Id, '<>2');
        end;
        case Ord of
            'desc':
                R.Ascending(false);
            'grp':
                R.SetCurrentKey(Grp);
            'grpdesc':
                begin
                    R.SetCurrentKey(Grp);
                    R.Ascending(false);
                end;
            'time':
                R.SetCurrentKey(T);
            'timedesc':
                begin
                    R.SetCurrentKey(T);
                    R.Ascending(false);
                end;
        end;
        if Opt = 'load' then
            R.SetLoadFields(Id);
        case How of
            'da':
                R.DeleteAll();
            'dat':
                R.DeleteAll(true);
            'each':
                if R.FindSet() then
                    repeat
                        R.Delete();
                    until R.Next() = 0;
        end;
    end;

    local procedure LeftT(): Text
    var
        R: Record "NB MX Trig";
        Rest: Text;
    begin
        if R.FindSet() then
            repeat
                Rest += Format(R.Id) + '=' + Format(R.Pics.Count()) + ' ';
            until R.Next() = 0;
        exit(Rest);
    end;

    local procedure CellT(Name: Text; Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean; How: Text; Flt: Text; Ord: Text; Mode: Text; Opt: Text; Want: Text)
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        SeedT(Rows, K, Mask, GrpMode, Roll);
        Cfg.SetTracked(Items, PicIds);
        Cfg.SetMode(Mode);
        RunT(How, Flt, Ord, Opt);
        Eq(Name, Kept() + ' R[' + LeftT() + ']' + StateText() + LogText(), Want);
    end;

    local procedure SeedB(Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean)
    var
        R: Record "NB MX Body";
        TempBlob: Codeunit "Temp Blob";
        Cfg: Codeunit "NB MX Cfg";
        Ins: InStream;
        n: Integer;
        j: Integer;
        M: Text;
        Item: Guid;
    begin
        Cfg.SetMode('');
        R.DeleteAll();
        Clear(Items);
        Clear(ItemNames);
        Clear(PicIds);
        Clear(State);
        for n := 1 to Rows do begin
            R.Init();
            R.Id := n;
            case GrpMode of
                'd':
                    R.Grp := 100 - n;
                't':
                    R.Grp := 7;
                'p':
                    R.Grp := 7 + (n div 2);
            end;
            if Roll and (n = 2) then
                R.T := 235959.999T
            else
                R.T := 100000T + n * 1000;
            PngIn(TempBlob, Ins);
            R.Pic.ImportStream(Ins, 'pic');
            M := CopyStr(Mask, n, 1);
            if M = '1' then
                for j := 1 to K do begin
                    PngIn(TempBlob, Ins);
                    R.Pics.ImportStream(Ins, 'set');
                end;
            if M = 'E' then begin
                PngIn(TempBlob, Ins);
                R.Pics.ImportStream(Ins, 'set');
            end;
            R.Insert();
            PicIds.Add(R.Pic.MediaId());
            if M = '1' then
                for j := 1 to K do begin
                    Items.Add(R.Pics.Item(j));
                    ItemNames.Add(Format(n) + '.' + Format(j));
                end;
            if M = 'E' then begin
                Item := R.Pics.Item(1);
                Items.Add(Item);
                ItemNames.Add(Format(n) + '.e');
                R.Pics.Remove(Item);
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' null' + Format(IsNullGuid(R.Pics.MediaId())));
            end;
            if M = 'X' then begin
                R.Pics.Insert(Items.Get(1));
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' same' + Format(R.Pics.MediaId() = FirstSet));
            end;
            if n = 1 then
                FirstSet := R.Pics.MediaId();
        end;
    end;

    local procedure RunB(How: Text; Flt: Text; Ord: Text; Opt: Text)
    var
        R: Record "NB MX Body";
    begin
        case Flt of
            'r23':
                R.SetRange(Id, 2, 3);
            'r12':
                R.SetRange(Id, 1, 2);
            'r1':
                R.SetRange(Id, 1);
            'or13':
                R.SetFilter(Id, '1|3');
            'g2r23':
                begin
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 3);
                    R.FilterGroup(0);
                end;
            'g2or13':
                begin
                    R.FilterGroup(2);
                    R.SetFilter(Id, '1|3');
                    R.FilterGroup(0);
                end;
            'and':
                begin
                    R.SetRange(Id, 1, 3);
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 4);
                    R.FilterGroup(0);
                end;
            'ne2':
                R.SetFilter(Id, '<>2');
        end;
        case Ord of
            'desc':
                R.Ascending(false);
            'grp':
                R.SetCurrentKey(Grp);
            'grpdesc':
                begin
                    R.SetCurrentKey(Grp);
                    R.Ascending(false);
                end;
            'time':
                R.SetCurrentKey(T);
            'timedesc':
                begin
                    R.SetCurrentKey(T);
                    R.Ascending(false);
                end;
        end;
        if Opt = 'load' then
            R.SetLoadFields(Id);
        case How of
            'da':
                R.DeleteAll();
            'dat':
                R.DeleteAll(true);
            'each':
                if R.FindSet() then
                    repeat
                        R.Delete();
                    until R.Next() = 0;
        end;
    end;

    local procedure LeftB(): Text
    var
        R: Record "NB MX Body";
        Rest: Text;
    begin
        if R.FindSet() then
            repeat
                Rest += Format(R.Id) + '=' + Format(R.Pics.Count()) + ' ';
            until R.Next() = 0;
        exit(Rest);
    end;

    local procedure CellB(Name: Text; Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean; How: Text; Flt: Text; Ord: Text; Mode: Text; Opt: Text; Want: Text)
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        SeedB(Rows, K, Mask, GrpMode, Roll);
        Cfg.SetTracked(Items, PicIds);
        Cfg.SetMode(Mode);
        RunB(How, Flt, Ord, Opt);
        Eq(Name, Kept() + ' R[' + LeftB() + ']' + StateText() + LogText(), Want);
    end;

    local procedure SeedS(Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean)
    var
        R: Record "NB MX BodySr";
        TempBlob: Codeunit "Temp Blob";
        Cfg: Codeunit "NB MX Cfg";
        Ins: InStream;
        n: Integer;
        j: Integer;
        M: Text;
        Item: Guid;
    begin
        Cfg.SetMode('');
        R.DeleteAll();
        Clear(Items);
        Clear(ItemNames);
        Clear(PicIds);
        Clear(State);
        for n := 1 to Rows do begin
            R.Init();
            R.Id := n;
            case GrpMode of
                'd':
                    R.Grp := 100 - n;
                't':
                    R.Grp := 7;
                'p':
                    R.Grp := 7 + (n div 2);
            end;
            if Roll and (n = 2) then
                R.T := 235959.999T
            else
                R.T := 100000T + n * 1000;
            PngIn(TempBlob, Ins);
            R.Pic.ImportStream(Ins, 'pic');
            M := CopyStr(Mask, n, 1);
            if M = '1' then
                for j := 1 to K do begin
                    PngIn(TempBlob, Ins);
                    R.Pics.ImportStream(Ins, 'set');
                end;
            if M = 'E' then begin
                PngIn(TempBlob, Ins);
                R.Pics.ImportStream(Ins, 'set');
            end;
            R.Insert();
            PicIds.Add(R.Pic.MediaId());
            if M = '1' then
                for j := 1 to K do begin
                    Items.Add(R.Pics.Item(j));
                    ItemNames.Add(Format(n) + '.' + Format(j));
                end;
            if M = 'E' then begin
                Item := R.Pics.Item(1);
                Items.Add(Item);
                ItemNames.Add(Format(n) + '.e');
                R.Pics.Remove(Item);
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' null' + Format(IsNullGuid(R.Pics.MediaId())));
            end;
            if M = 'X' then begin
                R.Pics.Insert(Items.Get(1));
                R.Modify();
                State.Add(Format(n) + ':cnt' + Format(R.Pics.Count()) + ' same' + Format(R.Pics.MediaId() = FirstSet));
            end;
            if n = 1 then
                FirstSet := R.Pics.MediaId();
        end;
    end;

    local procedure RunS(How: Text; Flt: Text; Ord: Text; Opt: Text)
    var
        R: Record "NB MX BodySr";
    begin
        case Flt of
            'r23':
                R.SetRange(Id, 2, 3);
            'r12':
                R.SetRange(Id, 1, 2);
            'r1':
                R.SetRange(Id, 1);
            'or13':
                R.SetFilter(Id, '1|3');
            'g2r23':
                begin
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 3);
                    R.FilterGroup(0);
                end;
            'g2or13':
                begin
                    R.FilterGroup(2);
                    R.SetFilter(Id, '1|3');
                    R.FilterGroup(0);
                end;
            'and':
                begin
                    R.SetRange(Id, 1, 3);
                    R.FilterGroup(2);
                    R.SetRange(Id, 2, 4);
                    R.FilterGroup(0);
                end;
            'ne2':
                R.SetFilter(Id, '<>2');
        end;
        case Ord of
            'desc':
                R.Ascending(false);
            'grp':
                R.SetCurrentKey(Grp);
            'grpdesc':
                begin
                    R.SetCurrentKey(Grp);
                    R.Ascending(false);
                end;
            'time':
                R.SetCurrentKey(T);
            'timedesc':
                begin
                    R.SetCurrentKey(T);
                    R.Ascending(false);
                end;
        end;
        if Opt = 'load' then
            R.SetLoadFields(Id);
        case How of
            'da':
                R.DeleteAll();
            'dat':
                R.DeleteAll(true);
            'each':
                if R.FindSet() then
                    repeat
                        R.Delete();
                    until R.Next() = 0;
        end;
    end;

    local procedure LeftS(): Text
    var
        R: Record "NB MX BodySr";
        Rest: Text;
    begin
        if R.FindSet() then
            repeat
                Rest += Format(R.Id) + '=' + Format(R.Pics.Count()) + ' ';
            until R.Next() = 0;
        exit(Rest);
    end;

    local procedure CellS(Name: Text; Rows: Integer; K: Integer; Mask: Text; GrpMode: Text; Roll: Boolean; How: Text; Flt: Text; Ord: Text; Mode: Text; Opt: Text; Want: Text)
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        SeedS(Rows, K, Mask, GrpMode, Roll);
        Cfg.SetTracked(Items, PicIds);
        Cfg.SetMode(Mode);
        RunS(How, Flt, Ord, Opt);
        Eq(Name, Kept() + ' R[' + LeftS() + ']' + StateText() + LogText(), Want);
    end;


    [Test]
    procedure Matrix_Plain_RowCounts()
    begin
        CellP('P1k1 1 da gd f: o: m:', 1, 1, '1', 'd', false, 'da', '', '', '', '', 'S[] P[] R[]');
        CellP('P1k1 1 dat gd f: o: m:', 1, 1, '1', 'd', false, 'dat', '', '', '', '', 'S[] P[] R[]');
        CellP('P1k2 1 da gd f: o: m:', 1, 2, '1', 'd', false, 'da', '', '', '', '', 'S[] P[] R[]');
        CellP('P1k2 1 dat gd f: o: m:', 1, 2, '1', 'd', false, 'dat', '', '', '', '', 'S[] P[] R[]');
        CellP('P2k1 11 da gd f: o: m:', 2, 1, '11', 'd', false, 'da', '', '', '', '', 'S[2.1,] P[] R[]');
        CellP('P2k1 11 dat gd f: o: m:', 2, 1, '11', 'd', false, 'dat', '', '', '', '', 'S[2.1,] P[] R[]');
        CellP('P2k2 11 da gd f: o: m:', 2, 2, '11', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,] P[] R[]');
        CellP('P2k2 11 dat gd f: o: m:', 2, 2, '11', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,] P[] R[]');
        CellP('P3k1 111 da gd f: o: m:', 3, 1, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,] P[] R[]');
        CellP('P3k1 111 dat gd f: o: m:', 3, 1, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,] P[] R[]');
        CellP('P3k2 111 da gd f: o: m:', 3, 2, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,3.1,3.2,] P[] R[]');
        CellP('P3k2 111 dat gd f: o: m:', 3, 2, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,3.1,3.2,] P[] R[]');
        CellP('P5k1 11111 da gd f: o: m:', 5, 1, '11111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,4.1,5.1,] P[] R[]');
        CellP('P5k1 11111 dat gd f: o: m:', 5, 1, '11111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,5.1,] P[] R[]');
        CellP('P5k2 11111 da gd f: o: m:', 5, 2, '11111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,] P[] R[]');
        CellP('P5k2 11111 dat gd f: o: m:', 5, 2, '11111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,] P[] R[]');
        CellP('P10k1 1111111111 da gd f: o: m:', 10, 1, '1111111111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,4.1,5.1,6.1,7.1,8.1,9.1,10.1,] P[] R[]');
        CellP('P10k1 1111111111 dat gd f: o: m:', 10, 1, '1111111111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,5.1,6.1,7.1,8.1,9.1,10.1,] P[] R[]');
        CellP('P10k2 1111111111 da gd f: o: m:', 10, 2, '1111111111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,6.1,6.2,7.1,7.2,8.1,8.2,9.1,9.2,10.1,10.2,] P[] R[]');
        CellP('P10k2 1111111111 dat gd f: o: m:', 10, 2, '1111111111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,6.1,6.2,7.1,7.2,8.1,8.2,9.1,9.2,10.1,10.2,] P[] R[]');
        CellP('P3k3 111 da gd f: o: m:', 3, 3, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,] P[] R[]');
        CellP('P3k3 111 dat gd f: o: m:', 3, 3, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,] P[] R[]');
        CellP('P5k3 11111 da gd f: o: m:', 5, 3, '11111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,4.1,4.2,4.3,5.1,5.2,5.3,] P[] R[]');
        CellP('P5k3 11111 dat gd f: o: m:', 5, 3, '11111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,4.1,4.2,4.3,5.1,5.2,5.3,] P[] R[]');
        CellP('P3k2 111 each gd f: o: m:', 3, 2, '111', 'd', false, 'each', '', '', '', '', 'S[] P[] R[]');
        CellP('P4k1 1111 da gd f: o: m:', 4, 1, '1111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 dat gd f: o: m:', 4, 1, '1111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_RowCounts()
    begin
        CellT('T1k1 1 da gd f: o: m:', 1, 1, '1', 'd', false, 'da', '', '', '', '', 'S[] P[] R[]');
        CellT('T1k1 1 dat gd f: o: m:', 1, 1, '1', 'd', false, 'dat', '', '', '', '', 'S[] P[] R[]');
        CellT('T1k2 1 da gd f: o: m:', 1, 2, '1', 'd', false, 'da', '', '', '', '', 'S[] P[] R[]');
        CellT('T1k2 1 dat gd f: o: m:', 1, 2, '1', 'd', false, 'dat', '', '', '', '', 'S[] P[] R[]');
        CellT('T2k1 11 da gd f: o: m:', 2, 1, '11', 'd', false, 'da', '', '', '', '', 'S[2.1,] P[] R[]');
        CellT('T2k1 11 dat gd f: o: m:', 2, 1, '11', 'd', false, 'dat', '', '', '', '', 'S[2.1,] P[] R[]');
        CellT('T2k2 11 da gd f: o: m:', 2, 2, '11', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,] P[] R[]');
        CellT('T2k2 11 dat gd f: o: m:', 2, 2, '11', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,] P[] R[]');
        CellT('T3k1 111 da gd f: o: m:', 3, 1, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,] P[] R[]');
        CellT('T3k1 111 dat gd f: o: m:', 3, 1, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,] P[] R[]');
        CellT('T3k2 111 da gd f: o: m:', 3, 2, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,3.1,3.2,] P[] R[]');
        CellT('T3k2 111 dat gd f: o: m:', 3, 2, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,3.1,3.2,] P[] R[]');
        CellT('T5k1 11111 da gd f: o: m:', 5, 1, '11111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,4.1,5.1,] P[] R[]');
        CellT('T5k1 11111 dat gd f: o: m:', 5, 1, '11111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,5.1,] P[] R[]');
        CellT('T5k2 11111 da gd f: o: m:', 5, 2, '11111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,] P[] R[]');
        CellT('T5k2 11111 dat gd f: o: m:', 5, 2, '11111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,] P[] R[]');
        CellT('T10k1 1111111111 da gd f: o: m:', 10, 1, '1111111111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,4.1,5.1,6.1,7.1,8.1,9.1,10.1,] P[] R[]');
        CellT('T10k1 1111111111 dat gd f: o: m:', 10, 1, '1111111111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,5.1,6.1,7.1,8.1,9.1,10.1,] P[] R[]');
        CellT('T10k2 1111111111 da gd f: o: m:', 10, 2, '1111111111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,6.1,6.2,7.1,7.2,8.1,8.2,9.1,9.2,10.1,10.2,] P[] R[]');
        CellT('T10k2 1111111111 dat gd f: o: m:', 10, 2, '1111111111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,3.1,3.2,4.1,4.2,5.1,5.2,6.1,6.2,7.1,7.2,8.1,8.2,9.1,9.2,10.1,10.2,] P[] R[]');
        CellT('T3k3 111 da gd f: o: m:', 3, 3, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,] P[] R[]');
        CellT('T3k3 111 dat gd f: o: m:', 3, 3, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,] P[] R[]');
        CellT('T5k3 11111 da gd f: o: m:', 5, 3, '11111', 'd', false, 'da', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,4.1,4.2,4.3,5.1,5.2,5.3,] P[] R[]');
        CellT('T5k3 11111 dat gd f: o: m:', 5, 3, '11111', 'd', false, 'dat', '', '', '', '', 'S[2.1,2.2,2.3,3.1,3.2,3.3,4.1,4.2,4.3,5.1,5.2,5.3,] P[] R[]');
        CellT('T3k2 111 each gd f: o: m:', 3, 2, '111', 'd', false, 'each', '', '', '', '', 'S[] P[] R[]');
        CellT('T4k1 1111 da gd f: o: m:', 4, 1, '1111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 dat gd f: o: m:', 4, 1, '1111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Plain_SetStates()
    begin
        CellP('P1k1 E da gd f: o: m:', 1, 1, 'E', 'd', false, 'da', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellP('P2k1 E1 da gd f: o: m:', 2, 1, 'E1', 'd', false, 'da', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellP('P3k1 E11 da gd f: o: m:', 3, 1, 'E11', 'd', false, 'da', '', '', '', '', 'S[1.e,3.1,] P[] R[] st(1:cnt0 nullNo)');
        CellP('P3k1 1E1 da gd f: o: m:', 3, 1, '1E1', 'd', false, 'da', '', '', '', '', 'S[2.e,3.1,] P[] R[] st(2:cnt0 nullNo)');
        CellP('P2k1 1X da gd f: o: m:', 2, 1, '1X', 'd', false, 'da', '', '', '', '', 'S[] P[] R[] st(2:cnt1 sameNo)');
        CellP('P3k1 0E1 da gd f: o: m:', 3, 1, '0E1', 'd', false, 'da', '', '', '', '', 'S[2.e,] P[] R[] st(2:cnt0 nullNo)');
        CellP('P1k1 E dat gd f: o: m:', 1, 1, 'E', 'd', false, 'dat', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellP('P2k1 E1 dat gd f: o: m:', 2, 1, 'E1', 'd', false, 'dat', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellP('P3k1 E11 dat gd f: o: m:', 3, 1, 'E11', 'd', false, 'dat', '', '', '', '', 'S[1.e,3.1,] P[] R[] st(1:cnt0 nullNo)');
        CellP('P3k1 1E1 dat gd f: o: m:', 3, 1, '1E1', 'd', false, 'dat', '', '', '', '', 'S[2.e,3.1,] P[] R[] st(2:cnt0 nullNo)');
        CellP('P2k1 1X dat gd f: o: m:', 2, 1, '1X', 'd', false, 'dat', '', '', '', '', 'S[] P[] R[] st(2:cnt1 sameNo)');
        CellP('P3k1 0E1 dat gd f: o: m:', 3, 1, '0E1', 'd', false, 'dat', '', '', '', '', 'S[2.e,] P[] R[] st(2:cnt0 nullNo)');
        Done();
    end;


    [Test]
    procedure Matrix_Plain_FilterOnPrimaryKey()
    begin
        CellP('P3k1 10X da gd f:r12 o: m:', 3, 1, '10X', 'd', false, 'da', 'r12', '', '', '', 'S[1.1,] P[3,] R[3=1 ] st(3:cnt1 sameNo)');
        CellP('P3k1 1X1 da gd f:r23 o: m:', 3, 1, '1X1', 'd', false, 'da', 'r23', '', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ] st(2:cnt1 sameNo)');
        CellP('P3k1 1X0 da gd f:r1 o: m:', 3, 1, '1X0', 'd', false, 'da', 'r1', '', '', '', 'S[1.1,] P[2,3,] R[2=1 3=0 ] st(2:cnt1 sameNo)');
        CellP('P3k1 10X dat gd f:r12 o: m:', 3, 1, '10X', 'd', false, 'dat', 'r12', '', '', '', 'S[1.1,] P[3,] R[3=1 ] st(3:cnt1 sameNo)');
        CellP('P3k1 1X1 dat gd f:r23 o: m:', 3, 1, '1X1', 'd', false, 'dat', 'r23', '', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ] st(2:cnt1 sameNo)');
        CellP('P3k1 1X0 dat gd f:r1 o: m:', 3, 1, '1X0', 'd', false, 'dat', 'r1', '', '', '', 'S[1.1,] P[2,3,] R[2=1 3=0 ] st(2:cnt1 sameNo)');
        CellP('P4k1 1111 da gd f:r23 o: m:', 4, 1, '1111', 'd', false, 'da', 'r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 da gd f:r23 o:desc m:', 4, 1, '1111', 'd', false, 'da', 'r23', 'desc', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 da gd f:r23 o:grp m:', 4, 1, '1111', 'd', false, 'da', 'r23', 'grp', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 da gd f:r23 o:grpdesc m:', 4, 1, '1111', 'd', false, 'da', 'r23', 'grpdesc', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 da gd f:or13 o: m:', 4, 1, '1111', 'd', false, 'da', 'or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellP('P4k1 1111 da gd f:g2r23 o: m:', 4, 1, '1111', 'd', false, 'da', 'g2r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 da gd f:g2or13 o: m:', 4, 1, '1111', 'd', false, 'da', 'g2or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellP('P4k1 1111 da gd f:and o: m:', 4, 1, '1111', 'd', false, 'da', 'and', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 da gd f:ne2 o: m:', 4, 1, '1111', 'd', false, 'da', 'ne2', '', '', '', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        CellP('P4k1 1111 da gd f:or13 o:desc m:', 4, 1, '1111', 'd', false, 'da', 'or13', 'desc', '', '', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:r23 o: m:', 4, 1, '1111', 'd', false, 'dat', 'r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:r23 o:desc m:', 4, 1, '1111', 'd', false, 'dat', 'r23', 'desc', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:r23 o:grp m:', 4, 1, '1111', 'd', false, 'dat', 'r23', 'grp', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:r23 o:grpdesc m:', 4, 1, '1111', 'd', false, 'dat', 'r23', 'grpdesc', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:or13 o: m:', 4, 1, '1111', 'd', false, 'dat', 'or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:g2r23 o: m:', 4, 1, '1111', 'd', false, 'dat', 'g2r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:g2or13 o: m:', 4, 1, '1111', 'd', false, 'dat', 'g2or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:and o: m:', 4, 1, '1111', 'd', false, 'dat', 'and', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellP('P4k1 1111 dat gd f:ne2 o: m:', 4, 1, '1111', 'd', false, 'dat', 'ne2', '', '', '', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        CellP('P4k1 1111 dat gd f:or13 o:desc m:', 4, 1, '1111', 'd', false, 'dat', 'or13', 'desc', '', '', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_SetStates()
    begin
        CellT('T1k1 E da gd f: o: m:', 1, 1, 'E', 'd', false, 'da', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellT('T2k1 E1 da gd f: o: m:', 2, 1, 'E1', 'd', false, 'da', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellT('T3k1 E11 da gd f: o: m:', 3, 1, 'E11', 'd', false, 'da', '', '', '', '', 'S[1.e,3.1,] P[] R[] st(1:cnt0 nullNo)');
        CellT('T3k1 1E1 da gd f: o: m:', 3, 1, '1E1', 'd', false, 'da', '', '', '', '', 'S[2.e,3.1,] P[] R[] st(2:cnt0 nullNo)');
        CellT('T2k1 1X da gd f: o: m:', 2, 1, '1X', 'd', false, 'da', '', '', '', '', 'S[] P[] R[] st(2:cnt1 sameNo)');
        CellT('T3k1 0E1 da gd f: o: m:', 3, 1, '0E1', 'd', false, 'da', '', '', '', '', 'S[2.e,] P[] R[] st(2:cnt0 nullNo)');
        CellT('T1k1 E dat gd f: o: m:', 1, 1, 'E', 'd', false, 'dat', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellT('T2k1 E1 dat gd f: o: m:', 2, 1, 'E1', 'd', false, 'dat', '', '', '', '', 'S[1.e,] P[] R[] st(1:cnt0 nullNo)');
        CellT('T3k1 E11 dat gd f: o: m:', 3, 1, 'E11', 'd', false, 'dat', '', '', '', '', 'S[1.e,3.1,] P[] R[] st(1:cnt0 nullNo)');
        CellT('T3k1 1E1 dat gd f: o: m:', 3, 1, '1E1', 'd', false, 'dat', '', '', '', '', 'S[2.e,3.1,] P[] R[] st(2:cnt0 nullNo)');
        CellT('T2k1 1X dat gd f: o: m:', 2, 1, '1X', 'd', false, 'dat', '', '', '', '', 'S[] P[] R[] st(2:cnt1 sameNo)');
        CellT('T3k1 0E1 dat gd f: o: m:', 3, 1, '0E1', 'd', false, 'dat', '', '', '', '', 'S[2.e,] P[] R[] st(2:cnt0 nullNo)');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_FilterOnPrimaryKey()
    begin
        CellT('T3k1 10X da gd f:r12 o: m:', 3, 1, '10X', 'd', false, 'da', 'r12', '', '', '', 'S[1.1,] P[3,] R[3=1 ] st(3:cnt1 sameNo)');
        CellT('T3k1 1X1 da gd f:r23 o: m:', 3, 1, '1X1', 'd', false, 'da', 'r23', '', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ] st(2:cnt1 sameNo)');
        CellT('T3k1 1X0 da gd f:r1 o: m:', 3, 1, '1X0', 'd', false, 'da', 'r1', '', '', '', 'S[1.1,] P[2,3,] R[2=1 3=0 ] st(2:cnt1 sameNo)');
        CellT('T3k1 10X dat gd f:r12 o: m:', 3, 1, '10X', 'd', false, 'dat', 'r12', '', '', '', 'S[1.1,] P[3,] R[3=1 ] st(3:cnt1 sameNo)');
        CellT('T3k1 1X1 dat gd f:r23 o: m:', 3, 1, '1X1', 'd', false, 'dat', 'r23', '', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ] st(2:cnt1 sameNo)');
        CellT('T3k1 1X0 dat gd f:r1 o: m:', 3, 1, '1X0', 'd', false, 'dat', 'r1', '', '', '', 'S[1.1,] P[2,3,] R[2=1 3=0 ] st(2:cnt1 sameNo)');
        CellT('T4k1 1111 da gd f:r23 o: m:', 4, 1, '1111', 'd', false, 'da', 'r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 da gd f:r23 o:desc m:', 4, 1, '1111', 'd', false, 'da', 'r23', 'desc', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 da gd f:r23 o:grp m:', 4, 1, '1111', 'd', false, 'da', 'r23', 'grp', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 da gd f:r23 o:grpdesc m:', 4, 1, '1111', 'd', false, 'da', 'r23', 'grpdesc', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 da gd f:or13 o: m:', 4, 1, '1111', 'd', false, 'da', 'or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellT('T4k1 1111 da gd f:g2r23 o: m:', 4, 1, '1111', 'd', false, 'da', 'g2r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 da gd f:g2or13 o: m:', 4, 1, '1111', 'd', false, 'da', 'g2or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellT('T4k1 1111 da gd f:and o: m:', 4, 1, '1111', 'd', false, 'da', 'and', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 da gd f:ne2 o: m:', 4, 1, '1111', 'd', false, 'da', 'ne2', '', '', '', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        CellT('T4k1 1111 da gd f:or13 o:desc m:', 4, 1, '1111', 'd', false, 'da', 'or13', 'desc', '', '', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:r23 o: m:', 4, 1, '1111', 'd', false, 'dat', 'r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:r23 o:desc m:', 4, 1, '1111', 'd', false, 'dat', 'r23', 'desc', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:r23 o:grp m:', 4, 1, '1111', 'd', false, 'dat', 'r23', 'grp', '', '', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:r23 o:grpdesc m:', 4, 1, '1111', 'd', false, 'dat', 'r23', 'grpdesc', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:or13 o: m:', 4, 1, '1111', 'd', false, 'dat', 'or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:g2r23 o: m:', 4, 1, '1111', 'd', false, 'dat', 'g2r23', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:g2or13 o: m:', 4, 1, '1111', 'd', false, 'dat', 'g2or13', '', '', '', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:and o: m:', 4, 1, '1111', 'd', false, 'dat', 'and', '', '', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        CellT('T4k1 1111 dat gd f:ne2 o: m:', 4, 1, '1111', 'd', false, 'dat', 'ne2', '', '', '', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        CellT('T4k1 1111 dat gd f:or13 o:desc m:', 4, 1, '1111', 'd', false, 'dat', 'or13', 'desc', '', '', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Done();
    end;


    [Test]
    procedure Matrix_Plain_Order()
    begin
        CellP('P4k1 1111 da gd f: o:desc m:', 4, 1, '1111', 'd', false, 'da', '', 'desc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P4k1 1111 da gd f: o:grp m:', 4, 1, '1111', 'd', false, 'da', '', 'grp', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P4k1 1111 da gd f: o:grpdesc m:', 4, 1, '1111', 'd', false, 'da', '', 'grpdesc', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 dat gd f: o:desc m:', 4, 1, '1111', 'd', false, 'dat', '', 'desc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P4k1 1111 dat gd f: o:grp m:', 4, 1, '1111', 'd', false, 'dat', '', 'grp', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P4k1 1111 dat gd f: o:grpdesc m:', 4, 1, '1111', 'd', false, 'dat', '', 'grpdesc', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Plain_SecondaryKeyTies()
    begin
        CellP('P3k1 111 da gt f: o:grp m:', 3, 1, '111', 't', false, 'da', '', 'grp', '', '', 'S[2.1,3.1,] P[] R[]');
        CellP('P3k1 111 da gt f:r23 o:grp m:', 3, 1, '111', 't', false, 'da', 'r23', 'grp', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ]');
        CellP('P4k1 1111 da gp f: o:grp m:', 4, 1, '1111', 'p', false, 'da', '', 'grp', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P3k1 111 da gt f: o:grpdesc m:', 3, 1, '111', 't', false, 'da', '', 'grpdesc', '', '', 'S[1.1,2.1,] P[] R[]');
        CellP('P3k1 111 da gt f:r23 o:grpdesc m:', 3, 1, '111', 't', false, 'da', 'r23', 'grpdesc', '', '', 'S[1.1,2.1,] P[1,] R[1=1 ]');
        CellP('P4k1 1111 da gp f: o:grpdesc m:', 4, 1, '1111', 'p', false, 'da', '', 'grpdesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P3k1 111 dat gt f: o:grp m:', 3, 1, '111', 't', false, 'dat', '', 'grp', '', '', 'S[2.1,3.1,] P[] R[]');
        CellP('P3k1 111 dat gt f:r23 o:grp m:', 3, 1, '111', 't', false, 'dat', 'r23', 'grp', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ]');
        CellP('P4k1 1111 dat gp f: o:grp m:', 4, 1, '1111', 'p', false, 'dat', '', 'grp', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P3k1 111 dat gt f: o:grpdesc m:', 3, 1, '111', 't', false, 'dat', '', 'grpdesc', '', '', 'S[1.1,2.1,] P[] R[]');
        CellP('P3k1 111 dat gt f:r23 o:grpdesc m:', 3, 1, '111', 't', false, 'dat', 'r23', 'grpdesc', '', '', 'S[1.1,2.1,] P[1,] R[1=1 ]');
        CellP('P4k1 1111 dat gp f: o:grpdesc m:', 4, 1, '1111', 'p', false, 'dat', '', 'grpdesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Plain_TimeKey()
    begin
        CellP('P4k1 1111 da gd f: o:time m:', 4, 1, '1111', 'd', false, 'da', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 da gdR f: o:time m:', 4, 1, '1111', 'd', true, 'da', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 da gd f: o:timedesc m:', 4, 1, '1111', 'd', false, 'da', '', 'timedesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P4k1 1111 da gdR f: o:timedesc m:', 4, 1, '1111', 'd', true, 'da', '', 'timedesc', '', '', 'S[1.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 da gdR f: o: m:', 4, 1, '1111', 'd', true, 'da', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 dat gd f: o:time m:', 4, 1, '1111', 'd', false, 'dat', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 dat gdR f: o:time m:', 4, 1, '1111', 'd', true, 'dat', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 dat gd f: o:timedesc m:', 4, 1, '1111', 'd', false, 'dat', '', 'timedesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellP('P4k1 1111 dat gdR f: o:timedesc m:', 4, 1, '1111', 'd', true, 'dat', '', 'timedesc', '', '', 'S[1.1,3.1,4.1,] P[] R[]');
        CellP('P4k1 1111 dat gdR f: o: m:', 4, 1, '1111', 'd', true, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Plain_LoadList()
    begin
        CellP('P3k1 111 da gd f: o: m: load', 3, 1, '111', 'd', false, 'da', '', '', '', 'load', 'S[2.1,3.1,] P[] R[]');
        CellP('P3k1 111 da gd f: o:grp m: load', 3, 1, '111', 'd', false, 'da', '', 'grp', '', 'load', 'S[1.1,2.1,] P[] R[]');
        CellP('P3k1 111 dat gd f: o: m: load', 3, 1, '111', 'd', false, 'dat', '', '', '', 'load', 'S[2.1,3.1,] P[] R[]');
        CellP('P3k1 111 dat gd f: o:grp m: load', 3, 1, '111', 'd', false, 'dat', '', 'grp', '', 'load', 'S[1.1,2.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_Order()
    begin
        CellT('T4k1 1111 da gd f: o:desc m:', 4, 1, '1111', 'd', false, 'da', '', 'desc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T4k1 1111 da gd f: o:grp m:', 4, 1, '1111', 'd', false, 'da', '', 'grp', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T4k1 1111 da gd f: o:grpdesc m:', 4, 1, '1111', 'd', false, 'da', '', 'grpdesc', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 dat gd f: o:desc m:', 4, 1, '1111', 'd', false, 'dat', '', 'desc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T4k1 1111 dat gd f: o:grp m:', 4, 1, '1111', 'd', false, 'dat', '', 'grp', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T4k1 1111 dat gd f: o:grpdesc m:', 4, 1, '1111', 'd', false, 'dat', '', 'grpdesc', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_SecondaryKeyTies()
    begin
        CellT('T3k1 111 da gt f: o:grp m:', 3, 1, '111', 't', false, 'da', '', 'grp', '', '', 'S[2.1,3.1,] P[] R[]');
        CellT('T3k1 111 da gt f:r23 o:grp m:', 3, 1, '111', 't', false, 'da', 'r23', 'grp', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ]');
        CellT('T4k1 1111 da gp f: o:grp m:', 4, 1, '1111', 'p', false, 'da', '', 'grp', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T3k1 111 da gt f: o:grpdesc m:', 3, 1, '111', 't', false, 'da', '', 'grpdesc', '', '', 'S[1.1,2.1,] P[] R[]');
        CellT('T3k1 111 da gt f:r23 o:grpdesc m:', 3, 1, '111', 't', false, 'da', 'r23', 'grpdesc', '', '', 'S[1.1,2.1,] P[1,] R[1=1 ]');
        CellT('T4k1 1111 da gp f: o:grpdesc m:', 4, 1, '1111', 'p', false, 'da', '', 'grpdesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T3k1 111 dat gt f: o:grp m:', 3, 1, '111', 't', false, 'dat', '', 'grp', '', '', 'S[2.1,3.1,] P[] R[]');
        CellT('T3k1 111 dat gt f:r23 o:grp m:', 3, 1, '111', 't', false, 'dat', 'r23', 'grp', '', '', 'S[1.1,3.1,] P[1,] R[1=1 ]');
        CellT('T4k1 1111 dat gp f: o:grp m:', 4, 1, '1111', 'p', false, 'dat', '', 'grp', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T3k1 111 dat gt f: o:grpdesc m:', 3, 1, '111', 't', false, 'dat', '', 'grpdesc', '', '', 'S[1.1,2.1,] P[] R[]');
        CellT('T3k1 111 dat gt f:r23 o:grpdesc m:', 3, 1, '111', 't', false, 'dat', 'r23', 'grpdesc', '', '', 'S[1.1,2.1,] P[1,] R[1=1 ]');
        CellT('T4k1 1111 dat gp f: o:grpdesc m:', 4, 1, '1111', 'p', false, 'dat', '', 'grpdesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_TimeKey()
    begin
        CellT('T4k1 1111 da gd f: o:time m:', 4, 1, '1111', 'd', false, 'da', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 da gdR f: o:time m:', 4, 1, '1111', 'd', true, 'da', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 da gd f: o:timedesc m:', 4, 1, '1111', 'd', false, 'da', '', 'timedesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T4k1 1111 da gdR f: o:timedesc m:', 4, 1, '1111', 'd', true, 'da', '', 'timedesc', '', '', 'S[1.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 da gdR f: o: m:', 4, 1, '1111', 'd', true, 'da', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 dat gd f: o:time m:', 4, 1, '1111', 'd', false, 'dat', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 dat gdR f: o:time m:', 4, 1, '1111', 'd', true, 'dat', '', 'time', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 dat gd f: o:timedesc m:', 4, 1, '1111', 'd', false, 'dat', '', 'timedesc', '', '', 'S[1.1,2.1,3.1,] P[] R[]');
        CellT('T4k1 1111 dat gdR f: o:timedesc m:', 4, 1, '1111', 'd', true, 'dat', '', 'timedesc', '', '', 'S[1.1,3.1,4.1,] P[] R[]');
        CellT('T4k1 1111 dat gdR f: o: m:', 4, 1, '1111', 'd', true, 'dat', '', '', '', '', 'S[2.1,3.1,4.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_EmptyOnDelete_LoadList()
    begin
        CellT('T3k1 111 da gd f: o: m: load', 3, 1, '111', 'd', false, 'da', '', '', '', 'load', 'S[2.1,3.1,] P[] R[]');
        CellT('T3k1 111 da gd f: o:grp m: load', 3, 1, '111', 'd', false, 'da', '', 'grp', '', 'load', 'S[1.1,2.1,] P[] R[]');
        CellT('T3k1 111 dat gd f: o: m: load', 3, 1, '111', 'd', false, 'dat', '', '', '', 'load', 'S[2.1,3.1,] P[] R[]');
        CellT('T3k1 111 dat gd f: o:grp m: load', 3, 1, '111', 'd', false, 'dat', '', 'grp', '', 'load', 'S[1.1,2.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Body_OnDeleteCode_Runs_SetRange()
    begin
        CellS('B3k1 111 dat gd f: o: m:sr', 3, 1, '111', 'd', false, 'dat', '', '', 'sr', '', 'S[2.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        CellS('B3k2 111 dat gd f: o: m:sr', 3, 2, '111', 'd', false, 'dat', '', '', 'sr', '', 'S[2.1,2.2,3.1,3.2,] P[2,3,] R[2=2 3=2 ]');
        CellS('B1k1 1 dat gd f: o: m:sr', 1, 1, '1', 'd', false, 'dat', '', '', 'sr', '', 'S[] P[] R[]');
        CellS('B3k1 111 dat gd f: o:desc m:sr', 3, 1, '111', 'd', false, 'dat', '', 'desc', 'sr', '', 'S[1.1,2.1,] P[1,2,] R[1=1 2=1 ]');
        CellS('B3k1 111 dat gd f: o:grp m:sr', 3, 1, '111', 'd', false, 'dat', '', 'grp', 'sr', '', 'S[1.1,2.1,] P[1,2,] R[1=1 2=1 ]');
        CellS('B4k1 1111 dat gd f:r23 o: m:sr', 4, 1, '1111', 'd', false, 'dat', 'r23', '', 'sr', '', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Done();
    end;


    [Test]
    procedure Matrix_Body_OnDeleteCode_NotRun_SetRange()
    begin
        CellS('B3k1 111 da gd f: o: m:sr', 3, 1, '111', 'd', false, 'da', '', '', 'sr', '', 'S[2.1,3.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Body_OnDeleteCode_Runs_Observed()
    begin
        CellB('B3k1 111 dat gd f: o: m:obs', 3, 1, '111', 'd', false, 'dat', '', '', 'obs', '', 'S[2.1,3.1,] P[] R[] L[1:3/3 2:3/3 3:3/3 ]');
        CellB('B3k2 111 dat gd f: o: m:obs', 3, 2, '111', 'd', false, 'dat', '', '', 'obs', '', 'S[2.1,2.2,3.1,3.2,] P[] R[] L[1:6/3 2:6/3 3:6/3 ]');
        CellB('B1k1 1 dat gd f: o: m:obs', 1, 1, '1', 'd', false, 'dat', '', '', 'obs', '', 'S[] P[] R[] L[1:1/1 ]');
        CellB('B3k1 111 dat gd f: o:desc m:obs', 3, 1, '111', 'd', false, 'dat', '', 'desc', 'obs', '', 'S[1.1,2.1,] P[] R[] L[3:3/3 2:3/3 1:3/3 ]');
        CellB('B3k1 111 dat gd f: o:grp m:obs', 3, 1, '111', 'd', false, 'dat', '', 'grp', 'obs', '', 'S[1.1,2.1,] P[] R[] L[3:3/3 2:3/3 1:3/3 ]');
        CellB('B4k1 1111 dat gd f:r23 o: m:obs', 4, 1, '1111', 'd', false, 'dat', 'r23', '', 'obs', '', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        CellB('B3k1 111 dat gd f: o: m:srobs', 3, 1, '111', 'd', false, 'dat', '', '', 'srobs', '', 'S[2.1,3.1,] P[2,3,] R[2=1 3=1 ] L[1:3/3 ]');
        CellB('B3k2 111 dat gd f: o: m:srobs', 3, 2, '111', 'd', false, 'dat', '', '', 'srobs', '', 'S[2.1,2.2,3.1,3.2,] P[2,3,] R[2=2 3=2 ] L[1:6/3 ]');
        CellB('B1k1 1 dat gd f: o: m:srobs', 1, 1, '1', 'd', false, 'dat', '', '', 'srobs', '', 'S[] P[] R[] L[1:1/1 ]');
        CellB('B3k1 111 dat gd f: o:desc m:srobs', 3, 1, '111', 'd', false, 'dat', '', 'desc', 'srobs', '', 'S[1.1,2.1,] P[1,2,] R[1=1 2=1 ] L[3:3/3 ]');
        CellB('B3k1 111 dat gd f: o:grp m:srobs', 3, 1, '111', 'd', false, 'dat', '', 'grp', 'srobs', '', 'S[1.1,2.1,] P[1,2,] R[1=1 2=1 ] L[3:3/3 ]');
        CellB('B4k1 1111 dat gd f:r23 o: m:srobs', 4, 1, '1111', 'd', false, 'dat', 'r23', '', 'srobs', '', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        CellB('B3k1 111 dat gd f: o: m:', 3, 1, '111', 'd', false, 'dat', '', '', '', '', 'S[2.1,3.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Body_OnDeleteCode_NotRun_Observed()
    begin
        CellB('B3k1 111 da gd f: o: m:obs', 3, 1, '111', 'd', false, 'da', '', '', 'obs', '', 'S[2.1,3.1,] P[] R[]');
        CellB('B3k1 111 da gd f: o: m:srobs', 3, 1, '111', 'd', false, 'da', '', '', 'srobs', '', 'S[2.1,3.1,] P[] R[]');
        CellB('B3k1 111 da gd f: o: m:', 3, 1, '111', 'd', false, 'da', '', '', '', '', 'S[2.1,3.1,] P[] R[]');
        Done();
    end;


    [Test]
    procedure Matrix_Body_OnDeleteCode_Runs_SetRangeLoadList()
    begin
        CellS('B3k1 111 dat gd f: o: m:sr load', 3, 1, '111', 'd', false, 'dat', '', '', 'sr', 'load', 'S[2.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Done();
    end;

}
