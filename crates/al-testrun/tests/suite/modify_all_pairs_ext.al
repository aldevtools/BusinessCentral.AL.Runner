// The cells of corpus PR 2498 (LTMAPairsExt), without its BC version guard; D4 is from al-runner issue 10437,
// measured on a local BC of the 30 series.
codeunit 96053 "LT MA Pairs Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Values(Row: Record "LT MA Pairs Row"): Text
    begin
        exit(Format(Row."No.") + ':' + Row."Field One" + '/' + Format(Row."Field Two") + '/' + Format(Row."Field Three", 0, 9));
    end;

    procedure Bit(Value: Boolean): Text
    begin
        if Value then
            exit('1');
        exit('0');
    end;
}

table 96056 "LT MA PX Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Txt"; Text[10]) { }
        field(3; "Int"; Integer) { }
        field(4; "Dat"; Date) { }
        field(5; "DT"; DateTime) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('T' + Format(Rec."No.") + ':' + Rec."Txt" + '/' + xRec."Txt" + ' ');
    end;
}

tableextension 96056 "LT MA PX Ext" extends "LT MA PX Row"
{
    fields
    {
        field(96056; "XTxt"; Text[10]) { }
        field(96057; "XInt"; Integer) { }
        field(96058; "XDat"; Date) { }
    }

    trigger OnBeforeModify()
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('B' + Format(Rec."No.") + ':' + Rec."Txt" + '/' + xRec."Txt" + ' ');
        if Rec."XTxt" = 'bump' then
            Rec."Int" := Rec."Int" + 100;
    end;

    trigger OnModify()
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('X' + Format(Rec."No.") + ':' + Rec."Txt" + '/' + xRec."Txt" + ' ');
        if Rec."XTxt" = 'bump' then
            Rec."XInt" := Rec."XInt" + 1000;
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('A' + Format(Rec."No.") + ':' + Rec."Txt" + '/' + xRec."Txt" + ' ');
    end;
}

table 96057 "LT MA PX Unique"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Txt"; Text[10]) { }
        field(3; "Int"; Integer) { }
        field(4; "Dec"; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(U; "Txt", "Int") { Unique = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('T' + Format(Rec."No.") + ' ');
    end;
}

codeunit 96057 "LT MA PX Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"LT MA PX Row", OnBeforeModifyEvent, '', false, false)]
    local procedure BeforeRow(var Rec: Record "LT MA PX Row"; var xRec: Record "LT MA PX Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('EB' + Log.Bit(RunTrigger) + Format(Rec."No.") + ':' + Rec."Txt" + '/' + xRec."Txt" + ' ');
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT MA PX Row", OnAfterModifyEvent, '', false, false)]
    local procedure AfterRow(var Rec: Record "LT MA PX Row"; var xRec: Record "LT MA PX Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('EA' + Log.Bit(RunTrigger) + Format(Rec."No.") + ':' + Rec."Txt" + '/' + xRec."Txt" + ' ');
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT MA PX Unique", OnBeforeModifyEvent, '', false, false)]
    local procedure BeforeUnique(var Rec: Record "LT MA PX Unique"; RunTrigger: Boolean)
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('EB' + Log.Bit(RunTrigger) + Format(Rec."No.") + ' ');
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT MA PX Unique", OnAfterModifyEvent, '', false, false)]
    local procedure AfterUnique(var Rec: Record "LT MA PX Unique"; RunTrigger: Boolean)
    var
        Log: Codeunit "LT MA Pairs Log";
    begin
        Log.Add('EA' + Log.Bit(RunTrigger) + Format(Rec."No.") + ' ');
    end;
}

codeunit 96058 "LT MA PX Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT MA Pairs Log";

    local procedure Setup()
    var
        Row: Record "LT MA PX Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 2 do begin
            Row.Init();
            Row."No." := I;
            Row."Txt" := 'x';
            Row."Int" := I;
            Row."XTxt" := 'y';
            Row."XInt" := I * 10;
            Row.Insert();
        end;
        Log.Take();
    end;

    local procedure SetupUnique(SameInt: Boolean)
    var
        Row: Record "LT MA PX Unique";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 2 do begin
            Row.Init();
            Row."No." := I;
            Row."Txt" := 'x' + Format(I);
            Row."Int" := I;
            if SameInt then
                Row."Int" := 7;
            Row.Insert();
        end;
        Commit();
        Log.Take();
    end;

    local procedure Rows() Result: Text
    var
        Row: Record "LT MA PX Row";
    begin
        if Row.FindSet() then
            repeat
                Result += StrSubstNo('%1:%2/%3/%4/%5;', Row."No.", Row."Txt", Row."Int", Row."XTxt", Row."XInt");
            until Row.Next() = 0;
    end;

    local procedure UniqueRows() Result: Text
    var
        Row: Record "LT MA PX Unique";
    begin
        if Row.FindSet() then
            repeat
                Result += StrSubstNo('%1:%2/%3/%4;', Row."No.", Row."Txt", Row."Int", Format(Row."Dec", 0, 9));
            until Row.Next() = 0;
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, actual <%2>.', Expected, Actual);
    end;

    local procedure ExpectDuplicate(Values: Text; ExpectedLog: Text)
    begin
        Expect('DB:RecordExists', GetLastErrorCode());
        Expect('There is already a record in table LT MA PX Unique that has the same values in a unique index for the following fields: ' + Values, GetLastErrorText());
        Expect(ExpectedLog, Log.Take());
    end;

    [Test]
    procedure E1_ExtendedTableRunTriggerTrue()
    var
        Row: Record "LT MA PX Row";
        Sub: Codeunit "LT MA PX Subscriber";
    begin
        Setup();
        BindSubscription(Sub);
        Row.ModifyAll("Txt", 'M', "XInt", 8, true);
        Expect('EB11:M/M B1:M/M T1:M/M X1:M/M A1:M/M EA11:M/M EB12:M/M B2:M/M T2:M/M X2:M/M A2:M/M EA12:M/M ', Log.Take());
        Expect('1:M/1/y/8;2:M/2/y/8;', Rows());
    end;

    [Test]
    procedure E2_ExtendedTableRunTriggerFalse()
    var
        Row: Record "LT MA PX Row";
        Sub: Codeunit "LT MA PX Subscriber";
    begin
        Setup();
        BindSubscription(Sub);
        Row.ModifyAll("XTxt", 'N', "XInt", 7, false);
        Expect('EB01:x/x EA01:x/x EB02:x/x EA02:x/x ', Log.Take());
        Expect('1:x/1/N/7;2:x/2/N/7;', Rows());
    end;

    [Test]
    procedure E3_FieldsATriggerWritesAreStored()
    var
        Row: Record "LT MA PX Row";
    begin
        Setup();
        Row.ModifyAll("Txt", 'W', "XTxt", 'bump', true);
        Expect('1:W/101/bump/1010;2:W/102/bump/1020;', Rows());
    end;

    [Test]
    procedure E4_AnotherArrayElementWritesTheReceiversRows()
    var
        Row: array[2] of Record "LT MA PX Row";
    begin
        Setup();
        Row[1].SetRange("No.", 1);
        Row[2].SetRange("No.", 2);
        Row[1].ModifyAll(Row[2]."Txt", 'a', Row[2]."Int", 5);
        Expect('1:a/5/y/10;2:x/2/y/20;', Rows());
    end;

    [Test]
    procedure D1_OldDateInFirstPair()
    var
        Row: Record "LT MA PX Row";
    begin
        Setup();
        asserterror Row.ModifyAll("Dat", DMY2Date(1, 1, 1752), "Int", 50);
        Expect('Cannot write the value 01/01/1752 to the field Dat in the table LT MA PX Row because the value is either too long or the content is invalid.', GetLastErrorText());
    end;

    [Test]
    procedure D2_OldDateTimeInSecondPairWithNoMatchingRow()
    var
        Row: Record "LT MA PX Row";
    begin
        Setup();
        Row.SetRange("No.", 100);
        // No error here. A table without extension and triggers, with RunTrigger written out, raised the date error with
        // no matching row. Which difference decides it is not measured.
        Row.ModifyAll("Int", 50, "DT", CreateDateTime(DMY2Date(1, 1, 1752), 120000T));
        Row.Reset();
        Expect('1:x/1/y/10;2:x/2/y/20;', Rows());
    end;

    [Test]
    procedure D3_OldDateInExtensionField()
    var
        Row: Record "LT MA PX Row";
    begin
        Setup();
        asserterror Row.ModifyAll("XInt", 50, "XDat", DMY2Date(1, 1, 1752));
        Expect('Cannot write the value 01/01/1752 to the field XDat in the table LT MA PX Row because the value is either too long or the content is invalid.', GetLastErrorText());
    end;

    [Test]
    procedure U1_BothKeyFieldsWrittenRunTriggerTrue()
    var
        Row: Record "LT MA PX Unique";
        Sub: Codeunit "LT MA PX Subscriber";
    begin
        SetupUnique(false);
        BindSubscription(Sub);
        asserterror Row.ModifyAll("Txt", 'z', "Int", 9, true);
        ExpectDuplicate('Txt=''z'',Int=''9''', 'EB11 T1 EA11 EB12 T2 ');
    end;

    [Test]
    procedure U2_BothKeyFieldsWrittenRunTriggerFalse()
    var
        Row: Record "LT MA PX Unique";
        Sub: Codeunit "LT MA PX Subscriber";
    begin
        SetupUnique(false);
        BindSubscription(Sub);
        asserterror Row.ModifyAll("Txt", 'z', "Int", 9, false);
        ExpectDuplicate('Txt=''z'',Int=''9''', 'EB01 EA01 EB02 ');
    end;

    [Test]
    procedure U3_OneKeyFieldWrittenOtherKeyFieldShared()
    var
        Row: Record "LT MA PX Unique";
    begin
        SetupUnique(true);
        asserterror Row.ModifyAll("Dec", 5, "Txt", 'z');
        ExpectDuplicate('Txt=''z'',Int=''7''', '');
    end;

    [Test]
    procedure U4_OneKeyFieldWrittenOtherKeyFieldDistinct()
    var
        Row: Record "LT MA PX Unique";
    begin
        SetupUnique(false);
        Row.ModifyAll("Txt", 'z', "Dec", 5);
        Expect('1:z/1/5;2:z/2/5;', UniqueRows());
    end;

    [Test]
    procedure U5_ValuesHeldByARowOutsideTheFilter()
    var
        Row: Record "LT MA PX Unique";
        Sub: Codeunit "LT MA PX Subscriber";
    begin
        SetupUnique(false);
        BindSubscription(Sub);
        Row.SetRange("No.", 1);
        asserterror Row.ModifyAll("Txt", 'x2', "Int", 2, true);
        ExpectDuplicate('Txt=''x2'',Int=''2''', 'EB11 T1 ');
    end;

    [Test]
    procedure D4_TheRowsModifyRanBeforeTheDateError()
    var
        Row: Record "LT MA PX Row";
        Sub: Codeunit "LT MA PX Subscriber";
    begin
        Setup();
        Commit();
        BindSubscription(Sub);
        asserterror Row.ModifyAll("Int", 5, "Dat", DMY2Date(1, 1, 1752), true);
        Expect('EB11:x/x B1:x/x T1:x/x X1:x/x ', Log.Take());
        asserterror Row.ModifyAll("Int", 5, "Dat", DMY2Date(1, 1, 1752));
        Expect('EB01:x/x ', Log.Take());
    end;
}
