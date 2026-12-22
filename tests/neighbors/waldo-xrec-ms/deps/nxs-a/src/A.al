// XApp A of the neighbor app: partner tables with extensions in the apps M (under test) and B to F, the log, the
// parent tables whose triggers insert or delete a row of "NXS Loc", and the event publishers.

table 54740 "NXS Loc"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
        Other: Record "NXS Loc";
    begin
        if (Log.GetMode() <> 'self') or ("Entry No." <> 1) then
            exit;
        Other.Init();
        Other."Entry No." := 2;
        Other.Validate(Name, 'CALLER');
        Other.Insert(true);
    end;
}

table 54741 "NXS Many8"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54742 "NXS Many10"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54743 "NXS Many10C"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54744 "NXS Many10T"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54745 "NXS Many9"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54746 "NXS Many11"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54747 "NXS Many8U"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54748 "NXS Many5"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54749 "NXS Six"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54750 "NXS SixDeps"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54751 "NXS Seven"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54752 "NXS Four"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54753 "NXS Own"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Aux; Text[30]) { }
        field(4; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NXS Own");
            Editable = false;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        RunMode();
    end;

    trigger OnDelete()
    begin
        RunMode();
    end;

    local procedure RunMode()
    var
        Log: Codeunit "NXS Log";
    begin
        case Log.GetMode() of
            'validate':
                Validate(Aux, 'AUXV');
            'testfield':
                TestField(Name);
            'getfilter':
                if GetFilter("Entry No.") <> '' then
                    Error('filter');
            'locktable':
                LockTable();
            'calcfields':
                CalcFields(Cnt);
            'getother':
                Get(900);
            'modify':
                Modify();
            'setrange':
                SetRange(Name, 'zz');
            'setfilter':
                SetFilter(Name, '<>zz');
            'find':
                if Find('=') then;
            'istemporary':
                if IsTemporary() then
                    Error('temporary');
        end;
    end;
}

table 54754 "NXS Many8I"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54755 "NXS Three5"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 54760 "NXS Parent"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
        Ev: Codeunit "NXS Events";
        Loc: Record "NXS Loc";
    begin
        case Log.GetMode() of
            'pardel':
                begin
                    Loc.Get(3);
                    Loc.Delete(true);
                end;
            'tableraise':
                OnParentRaised('ins');
            'cuevent':
                Ev.Raise('ins');
            'tableevent':
                ;
            else begin
                Loc.Init();
                Loc."Entry No." := 3;
                Loc.Validate(Name, 'CALLER');
                Loc.Insert(true);
            end;
        end;
    end;

    trigger OnModify()
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;

    trigger OnDelete()
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Get(3);
        Loc.Delete(true);
    end;

    [IntegrationEvent(false, false)]
    procedure OnParentRaised(Kind: Text)
    begin
    end;
}

table 54761 "NXS ParentX"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// Checks each tag's xRec and the order the tags of one trigger ran in (Group): BC's order is an app after the apps it
// depends on, by object id inside an app (XRecMsTablesTests.al Many8/Many10 cells, corpus PR 1829).
codeunit 54762 "NXS Log"
{
    SingleInstance = true;

    var
        Expected: Text;
        Bad: Text;
        Mode: Text;
        Seen: Integer;
        Group: List of [Text];
        GroupTrigger: Text;

    procedure Reset(NewExpected: Text)
    begin
        Expected := NewExpected;
        Bad := '';
        Seen := 0;
        Clear(Group);
        GroupTrigger := '';
    end;

    procedure Check(Tag: Text; Value: Text)
    begin
        Seen += 1;
        if Value <> Expected then
            Bad += Tag + '=' + Value + ';';
        CheckOrder(Tag);
    end;

    // Tag: <app letter><extension number>.<trigger>; the numbers rise with the object ids inside an app. C depends on B and
    // D, the main app (M) on every other app; B, D, E and F do not depend on each other.
    local procedure CheckOrder(Tag: Text)
    var
        TriggerName: Text;
        Earlier: Text;
    begin
        TriggerName := CopyStr(Tag, StrPos(Tag, '.') + 1);
        if TriggerName <> GroupTrigger then begin
            Clear(Group);
            GroupTrigger := TriggerName;
        end;
        foreach Earlier in Group do
            if RunsAfter(Earlier, Tag) then
                Bad += 'order:' + Earlier + '>' + Tag + ';';
        Group.Add(Tag);
    end;

    // Whether tag A must run after tag B in BC's order.
    local procedure RunsAfter(A: Text; B: Text): Boolean
    var
        AppA: Text;
        AppB: Text;
        NoA: Integer;
        NoB: Integer;
    begin
        AppA := CopyStr(A, 1, 1);
        AppB := CopyStr(B, 1, 1);
        if AppA = AppB then begin
            Evaluate(NoA, CopyStr(A, 2, StrPos(A, '.') - 2));
            Evaluate(NoB, CopyStr(B, 2, StrPos(B, '.') - 2));
            exit(NoA > NoB);
        end;
        exit((AppA = 'M') or ((AppA = 'C') and ((AppB = 'B') or (AppB = 'D'))));
    end;

    procedure Verify(Triggers: Integer)
    begin
        if (Bad <> '') or (Seen <> Triggers) then
            Error('seen %1 of %2, wrong xRec: %3', Seen, Triggers, Bad);
    end;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;
}

codeunit 54763 "NXS Events"
{
    [IntegrationEvent(false, false)]
    procedure OnRaised(Kind: Text)
    begin
    end;

    [BusinessEvent(false)]
    procedure OnBizRaised(Kind: Text)
    begin
    end;

    procedure Raise(Kind: Text)
    begin
        OnRaised(Kind);
    end;

    procedure RaiseBiz(Kind: Text)
    begin
        OnBizRaised(Kind);
    end;
}
