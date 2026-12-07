codeunit 70440 "NXT Dep Log"
{
    SingleInstance = true;

    var
        Values: Dictionary of [Text, Text];

    procedure Reset()
    begin
        Clear(Values);
    end;

    procedure Note(Site: Text; Value: Text)
    begin
        if not Values.ContainsKey(Site) then
            Values.Add(Site, Value);
    end;

    procedure Get(Site: Text): Text
    var
        Value: Text;
    begin
        if Values.Get(Site, Value) then
            exit(Value);
        exit('<not noted>');
    end;
}

// Its own OnDelete validates; the app under test extends it with a field only.
table 70442 "NXT Dep Own"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEPOWN.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// Its own OnDelete validates; the app under test extends it with an extension that declares OnBeforeDelete.
table 70443 "NXT Dep Own Trig"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEPOWNT.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// No own trigger; the app under test extends it and validates Aux in its extension's OnBeforeDelete.
table 70441 "NXT Dep Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEPROW.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// Its own OnDelete validates, and no extension extends it (D0_DeleteAll_Range :1739).
table 70444 "NXT Dep Zero"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEP0.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

// Its own OnDelete validates, and one extension of this app adds a field (DS_DeleteAll_Range :1801).
table 70445 "NXT Dep Self"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEPS.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70446 "NXT Dep Self E1" extends "NXT Dep Self"
{
    fields
    {
        field(70446; "NXT Dep Note"; Text[30]) { }
    }
}

// Its own OnDelete validates, and two extensions of this app add a field each: the cells measure none or one.
table 70447 "NXT Dep Two"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEP2.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

tableextension 70448 "NXT Dep Two E1" extends "NXT Dep Two"
{
    fields
    {
        field(70448; "NXT Dep Note"; Text[30]) { }
    }
}

tableextension 70449 "NXT Dep Two E2" extends "NXT Dep Two"
{
    fields
    {
        field(70449; "NXT Dep Note 2"; Text[30]) { }
    }
}

// No own trigger; the app under test extends it, and its extension's OnBeforeDelete validates Aux in a procedure.
table 70490 "NXT Dep Row Proc"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEPRP.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// An own OnModify, which a delete never runs; the app under test extends it and validates Aux in its extension's
// OnBeforeDelete.
table 70491 "NXT Dep Row Own Trig"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXT Dep Log";
            begin
                Log.Note('DEPRT.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Note := 'MOD';
    end;
}
