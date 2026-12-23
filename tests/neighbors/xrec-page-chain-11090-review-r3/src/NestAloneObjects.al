// The pinned Validate nest (module header of crates/al-vm/src/records/xrec_view_to_rec.rs) in contexts where the one-view
// rule does not apply to the written record: main's pinned write still reaches the record there.
table 52301 "NB3 NA Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; K; Text[50])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB3 NA Log";
                Other: Record "NB3 NA Row";
            begin
                if Log.Is('currentkey') or Log.Is('currentkey+ascending') then
                    xRec.SetCurrentKey(K);
                if Log.Is('ascending') then
                    xRec.SetAscending(Code, false);
                if Log.Is('currentkey+ascending') then
                    xRec.SetAscending(K, false);
                if Log.Is('ascendingflag') then
                    xRec.Ascending(false);
                if Log.Is('setview') then
                    xRec.SetView('SORTING(Code) ORDER(Descending)');
                if Log.Is('markedonly') then
                    xRec.MarkedOnly(true);
                if Log.Is('mark') then
                    xRec.Mark(true);
                if Log.Is('clearmarks') then
                    xRec.ClearMarks();
                if Log.Is('filtergroup') then
                    xRec.FilterGroup(2);
                if Log.Is('loadfields') then
                    xRec.SetLoadFields(K);
                if Log.Is('security') then
                    xRec.SecurityFiltering(SecurityFilter::Ignored);
                if Log.Is('otherfilter') then
                    xRec.SetRange(Code, 'R1');
                if Log.Is('copyfilters') then begin
                    Other.SetRange(K, 'K');
                    xRec.CopyFilters(Other);
                end;
                if Log.Is('reset') then
                    xRec.Reset();
                if Log.Is('nested-currentkey') then
                    xRec.SetCurrentKey(K);
                if Log.Is('nested') or Log.Is('nested-currentkey') then
                    Validate(N, 1)
                else
                    if Log.Marked() then
                        xRec.MarkedOnly(true)
                    else
                        xRec.SetRange(K, 'K');
            end;
        }
        field(3; N; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB3 NA Log";
            begin
                if Log.Marked() then
                    xRec.MarkedOnly(true)
                else
                    xRec.SetRange(K, 'K');
            end;
        }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
        key(K2; K) { }
    }
}

table 52302 "NB3 NA Driver"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "NB3 NA Log";
    begin
        Log.RunNest();
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB3 NA Log";
    begin
        Log.RunNest();
    end;
}

codeunit 52302 "NB3 NA Log"
{
    SingleInstance = true;

    var
        Mode: Text;
        Seen: Text;

    procedure Reset(NewMode: Text)
    begin
        Mode := NewMode;
        Seen := '';
    end;

    procedure Is(M: Text): Boolean
    begin
        exit(Mode.Split(':').Get(1) = M);
    end;

    procedure Marked(): Boolean
    begin
        exit(Mode.Split(':').Get(2) = 'marked');
    end;

    procedure Dump(): Text
    begin
        exit(Seen);
    end;

    // What the pinned write gives the record: the filter on K, in group 0 or 2, or the MarkedOnly state.
    procedure State(var R: Record "NB3 NA Row"): Text
    var
        F: Text;
    begin
        if Marked() then
            exit(Format(R.MarkedOnly()));
        R.FilterGroup(0);
        F := R.GetFilter(K);
        R.FilterGroup(2);
        exit(F + R.GetFilter(K));
    end;

    procedure RunNest()
    var
        R: Record "NB3 NA Row";
    begin
        R.Code := 'R1';
        R.Insert();
        R.Validate(K, 'V');
        Seen := State(R);
    end;
}
