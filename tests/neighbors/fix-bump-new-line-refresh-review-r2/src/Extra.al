// Neighbors of the part SetValue after the failed Boom (StaleUpdateNewLineFacts.al:1117 PartMethod_SetValueFieldControl).
codeunit 74590 "NL FS R2 Part SetValue Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT FUG Log";

    local procedure OpenBoomed(var P: TestPage "LT FUG Host")
    var
        Line: Record "LT FUG Line";
    begin
        Line.DeleteAll();
        Line."Batch Name" := 'B1';
        Line."Line No." := 10000;
        Line."No." := 'A';
        Line.Insert();
        Log.SetStartBatch('B3');
        P.OpenEdit();
        asserterror P.Lines.Boom.SetValue(1);
        Log.Take();
    end;

    // The measured shape: a field with a table OnValidate, no page trigger. Log then TestRowNotFound.
    [Test]
    procedure Part_SetValueNo()
    var
        P: TestPage "LT FUG Host";
    begin
        OpenBoomed(P);
        asserterror P.Lines."No.".SetValue('X');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('step: %1', GetLastErrorText());
        if Log.Take() <> 'L.No:X' then
            Error('log');
    end;

    // A field without a table OnValidate (a control the extension adds): TestRowNotFound, nothing logged.
    [Test]
    procedure Part_SetValueNoTableTrigger()
    var
        P: TestPage "LT FUG Host";
    begin
        OpenBoomed(P);
        asserterror P.Lines.Desc2.SetValue('X');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('step: %1', GetLastErrorText());
    end;

    // An extension trigger on the control: main's path.
    [Test]
    procedure Part_SetValueWithExtensionTrigger()
    var
        P: TestPage "LT FUG Host";
    begin
        OpenBoomed(P);
        asserterror P.Lines.Description.SetValue('Y');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('step: %1', GetLastErrorText());
    end;

    // The table OnValidate raises an error on the blank part line: TestRowNotFound after the trigger ran
    // (StaleUpdateNewLineFacts.al PartMethod_SetValueTableError).
    [Test]
    procedure Part_SetValueNoBoomEntry()
    var
        P: TestPage "LT FUG Host";
    begin
        OpenBoomed(P);
        asserterror P.Lines."No.".SetValue('BOOM');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('step: %1', GetLastErrorText());
        if Log.Take() <> 'L.No:BOOM' then
            Error('log');
    end;
}

pageextension 74591 "NL FS R2 Part Ext" extends "LT FUG Part"
{
    layout
    {
        modify(Description)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('E.Desc');
            end;
        }
        addlast(Lines)
        {
            field(Desc2; Rec.Description)
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Log: Codeunit "LT FUG Log";
}
