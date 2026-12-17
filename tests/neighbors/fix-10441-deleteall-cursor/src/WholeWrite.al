// A whole write into Rec by the own OnDelete of row 1 of a DeleteAll(true) through the cursor (Rec := Other), and the
// rows after it: the cursor reads each row from the table when the loop reaches it (corpus PR 2032 at 6acb0cd2
// DeleteAllRowViewTests.al:571 DeleteAllTrue_ModifyNextRowInFirst_NextRowReadsNewValue, :1385
// DeleteAllTrue_ModifyRecInFirst_DeletesAllRows), so row 1's write does not carry into them, and a freshly read row's own
// OnDelete Validate gets the copy (corpus PR 2010 at a4033236 XRecOwnValidateTests.al T0_DeleteAll_Range :783,
// T1D_DeleteAll_Range :857): a chain of measured shapes, flagged xrec-copy-at-call.

// The log of these neighbors, a List as the T1D cells' log holds it (XRecOwnValidateObjects.al:452-467).
codeunit 70813 "NDC WW Log"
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

    procedure Get(): Text
    var
        Line: Text;
        All: Text;
    begin
        foreach Line in Lines do
            All += Line + ';';
        exit(All);
    end;
}

// The T1D cells' table (XRecOwnValidateObjects.al:252-296) with a whole write into Rec at the end of row 1's OnDelete.
table 70811 "NDC WW Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NDC WW Log";
            begin
                Log.Add('V r=' + Note + '/' + Format(Aux) + ' x=' + xRec.Note + '/' + Format(xRec.Aux) + ' xf=' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "NDC WW Row";
    begin
        Note := 'TRIG';
        ReadX('D');
        Validate(Aux, 9);
        if "Entry No." = 1 then begin
            Other := Rec;
            Rec := Other;
        end;
    end;

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "NDC WW Log";
    begin
        Log.Add('P.' + Tag + ' x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The T1D cells' extension (XRecOwnValidateObjects.al:394-414).
tableextension 70812 "NDC WW Ext" extends "NDC WW Row"
{
    fields
    {
        field(70812; "NDC WW E1"; Text[30]) { }
    }

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NDC WW Log";
    begin
        Log.Add('E.BI x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NDC WW Log";
    begin
        Log.Add('E.BD x=' + xRec.Note + '/' + Format(xRec.Aux));
    end;
}

// The same table without an extension (the T0 cells' layout, XRecOwnValidateTests.al T0_DeleteAll_Range :783).
table 70814 "NDC WW Plain"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NDC WW Log";
            begin
                Log.Add('V r=' + Note + '/' + Format(Aux) + ' x=' + xRec.Note + '/' + Format(xRec.Aux) + ' xf=' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "NDC WW Plain";
    begin
        Note := 'TRIG';
        Validate(Aux, 9);
        if "Entry No." = 1 then begin
            Other := Rec;
            Rec := Other;
        end;
    end;
}

// A table whose code names no xRec, with the same whole write in row 1.
table 70815 "NDC WW Quiet"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "NDC WW Quiet";
        Log: Codeunit "NDC WW Log";
    begin
        Log.Add(Format("Entry No.") + ' ' + Note);
        if "Entry No." = 1 then begin
            Other := Rec;
            Rec := Other;
        end;
    end;
}

codeunit 70816 "NDC WW Tests"
{
    Subtype = Test;

    // No code of the table names xRec: every row runs after row 1's whole write.
    [Test]
    procedure WholeWriteInRow1_NoXRecNamed_RowsRun()
    var
        R: Record "NDC WW Quiet";
        Log: Codeunit "NDC WW Log";
        i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 3 do begin
            R."Entry No." := i;
            R.Note := 'ROW' + Format(i);
            R.Insert(false);
        end;
        Log.Reset();
        R.SetRange("Entry No.", 1, 3);
        R.DeleteAll(true);
        if Log.Get() <> '1 ROW1;2 ROW2;3 ROW3;' then
            Error('rows run: %1', Log.Get());
    end;

    // The T1D layout: rows 2 and 3 come after row 1's whole write into Rec; their own OnDelete's Validate gets the copy,
    // as on main.
    [Test]
    procedure WholeWriteInRow1_T1D_LaterRowsXRec()
    var
        R: Record "NDC WW Row";
        Log: Codeunit "NDC WW Log";
        i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 3 do begin
            R."Entry No." := i;
            R.Note := 'ROW' + Format(i);
            R.Aux := 2 * i;
            R.Insert(false);
        end;
        Log.Reset();
        R.SetRange("Entry No.", 1, 3);
        R.Note := 'CALL';
        R.DeleteAll(true);
        if (StrPos(Log.Get(), 'V r=TRIG/9 x=ROW2/4 ') = 0) or (StrPos(Log.Get(), 'V r=TRIG/9 x=ROW3/6 ') = 0) then
            Error('rows 2 and 3: %1', Log.Get());
    end;

    // The T0 layout (no extension): the same rows, the same copy.
    [Test]
    procedure WholeWriteInRow1_NoExtension_LaterRowsXRec()
    var
        R: Record "NDC WW Plain";
        Log: Codeunit "NDC WW Log";
        i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 3 do begin
            R."Entry No." := i;
            R.Note := 'ROW' + Format(i);
            R.Aux := 2 * i;
            R.Insert(false);
        end;
        Log.Reset();
        R.SetRange("Entry No.", 1, 3);
        R.DeleteAll(true);
        if (StrPos(Log.Get(), 'V r=TRIG/9 x=ROW2/4 ') = 0) or (StrPos(Log.Get(), 'V r=TRIG/9 x=ROW3/6 ') = 0) then
            Error('rows 2 and 3: %1', Log.Get());
    end;
}
