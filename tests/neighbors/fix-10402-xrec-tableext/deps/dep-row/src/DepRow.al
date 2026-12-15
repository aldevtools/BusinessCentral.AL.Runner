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

// Its own OnDelete validates, and no extension extends it (D0_DeleteAll_Range :1884).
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

// Its own OnDelete validates, and one extension of this app adds a field (DS_DeleteAll_Range :1944).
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

// The log of the DR copies below, as XovXaObjects.al:12-38 ("XA XOV Log"): its Add is the one the DR pin names.
codeunit 70492 "NXT Dep Line Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;
}

// A copy of DR's table (XovXaObjects.al:165-195, "XA XOV DR"): no own trigger, a ReadX that logs xRec.
table 70493 "NXT Dep DR"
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
                Log.Note('70493.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "NXT Dep Line Log";
    begin
        Log.Add('P.' + Tag + ' x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The same; the app under test's extension declares a second trigger.
table 70494 "NXT Dep DR Two Trig"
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
                Log.Note('70494.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "NXT Dep Line Log";
    begin
        Log.Add('P.' + Tag + ' x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The same; the app under test's extension declares a field trigger.
table 70495 "NXT Dep DR Field Trig"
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
                Log.Note('70495.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "NXT Dep Line Log";
    begin
        Log.Add('P.' + Tag + ' x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The same, its ReadX logs the tag only: the callee differs from DR's.
table 70496 "NXT Dep DR Callee"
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
                Log.Note('70496.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "NXT Dep Line Log";
    begin
        Log.Add('P.' + Tag);
    end;
}

// "NXT Dep Own" again; the app under test extends it with two extensions, a field each.
table 70497 "NXT Dep Own Two"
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
                Log.Note('DEPOWN2.AUX', xRec.Note + '/' + xRec.GetFilters());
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

// "NXT Dep DR" again; the app under test extends it with DR's extension and one that adds a field only.
table 70498 "NXT Dep DR Plus"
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
                Log.Note('70498.AUX', xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "NXT Dep Line Log";
    begin
        Log.Add('P.' + Tag + ' x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// "NXT Dep Zero" for the subscriber test of the app under test, which subscribes to its OnBeforeDeleteEvent.
table 70499 "NXT Dep Zero Sub"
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
                Log.Note('DEP0S.AUX', xRec.Note + '/' + xRec.GetFilters());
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
