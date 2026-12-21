// One test per neighbor of the per-global Held mark (`SingleMark::Held`, `HeldGlobals`): the xRec of an insert is read by a
// trigger that writes only globals of the SingleInstance log "NHM Log" (`Lines`, `Hits`). A read of a written global of the
// log marks the entry, a read of a global no trigger wrote does not, and a read of the other instance's global is the same.

tableextension 51101 "NHM Own Ext" extends "NHM Own"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log";
    begin
        Log.Add('B.BI x=' + xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NHM Log";
    begin
        Log.Add('B.AI x=' + xRec.Name);
    end;
}

// OnBeforeInsert assigns BeforeInsert the blank xRec (the value it already held), OnAfterInsert writes only AfterInsert,
// OnBeforeDelete only BeforeDelete, OnAfterDelete clears the empty Cleared and adds 0 to Count (the value it held).
tableextension 51102 "NHM Own2 Ext" extends "NHM Own2"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.SetBeforeInsert(xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.SetAfterInsert(xRec.Name + 'a');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.SetBeforeDelete(xRec.Name + 'd');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.ResetCleared(xRec.Name);
        Log.AddZero(xRec.Name);
    end;
}


// "NHM Own3" to "NHM Own9": the extension trigger reads xRec and its only access of the SingleInstance log "NHM Log3" is a
// builtin that only reads its receiver (ContainsKey, Count, Contains), with and without a global of the table extension
// that keeps the xRec; "NHM Own9" writes a global of the log and keeps the xRec in the extension global. The test reads
// only the log's `Last` (never written by the first three) or the extension global.
tableextension 51103 "NHM Own3 Ext" extends "NHM Own3"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        if Log.Has(xRec.Name) then;
    end;
}

tableextension 51104 "NHM Own4 Ext" extends "NHM Own4"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        if Log.CountItems() > StrLen(xRec.Name) then;
    end;
}

tableextension 51105 "NHM Own5 Ext" extends "NHM Own5"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        if Log.HasItem(xRec.Name) then;
    end;
}

tableextension 51106 "NHM Own6 Ext" extends "NHM Own6"
{
    var
        Kept: Text;

    procedure GetKept(): Text
    begin
        exit(Kept);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept := xRec.Name;
        if Log.Has(xRec.Name) then;
    end;
}

tableextension 51107 "NHM Own7 Ext" extends "NHM Own7"
{
    var
        Kept: Text;

    procedure GetKept(): Text
    begin
        exit(Kept);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept := xRec.Name;
        if Log.CountItems() > StrLen(xRec.Name) then;
    end;
}

tableextension 51108 "NHM Own8 Ext" extends "NHM Own8"
{
    var
        Kept: Text;

    procedure GetKept(): Text
    begin
        exit(Kept);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept := xRec.Name;
        if Log.HasItem(xRec.Name) then;
    end;
}

tableextension 51109 "NHM Own9 Ext" extends "NHM Own9"
{
    var
        Kept: Text;

    procedure GetKept(): Text
    begin
        exit(Kept);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept := xRec.Name;
        Log.SetLast(xRec.Name);
    end;
}

// "NHM Own10" to "NHM Own16": the trigger reads xRec and writes the SingleInstance log "NHM Log3"'s `Last` with the value
// it already holds (a blank xRec), and keeps the xRec in a place outside the singles by a builtin that changes it in place:
// a TextBuilder, a JsonObject, a List through a local variable and through a by-value parameter, the headers of an
// HttpRequestMessage through a local HttpHeaders, an XmlElement, a temporary record of the extension (Validate, Modify).
// No single's value changes, so main flags the test that reads the kept place at the trigger.
tableextension 51110 "NHM Own10 Ext" extends "NHM Own10"
{
    var
        Kept: TextBuilder;

    procedure GetKept(): Integer
    begin
        exit(Kept.Length());
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept.Append('x=' + xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51111 "NHM Own11 Ext" extends "NHM Own11"
{
    var
        Kept: JsonObject;

    procedure GetKept(): Integer
    begin
        exit(Kept.Keys().Count());
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept.Add('n', xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51112 "NHM Own12 Ext" extends "NHM Own12"
{
    var
        Items: List of [Text];

    procedure GetKept(): Integer
    begin
        exit(Items.Count());
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
        Alias: List of [Text];
    begin
        Alias := Items;
        Alias.Add(xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51113 "NHM Own13 Ext" extends "NHM Own13"
{
    var
        Items: List of [Text];

    procedure GetKept(): Integer
    begin
        exit(Items.Count());
    end;

    local procedure AddTo(Target: List of [Text]; Value: Text)
    begin
        Target.Add(Value);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        AddTo(Items, xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51114 "NHM Own14 Ext" extends "NHM Own14"
{
    var
        Req: HttpRequestMessage;

    procedure GetKept(): Boolean
    var
        Headers: HttpHeaders;
    begin
        Req.GetHeaders(Headers);
        exit(Headers.Contains('X-N'));
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
        Headers: HttpHeaders;
    begin
        Req.GetHeaders(Headers);
        Headers.Add('X-N', 'x=' + xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51115 "NHM Own15 Ext" extends "NHM Own15"
{
    var
        El: XmlElement;

    procedure InitEl()
    begin
        El := XmlElement.Create('r');
    end;

    procedure GetKept(): Boolean
    var
        Value: Text;
    begin
        exit(El.Attributes().Count() > 0);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        El.SetAttribute('n', xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51116 "NHM Own16 Ext" extends "NHM Own16"
{
    var
        Tmp: Record "NHM Own" temporary;

    procedure InitTmp()
    begin
        Tmp."Entry No." := 1;
        Tmp.Name := 'OLD';
        Tmp.Insert();
    end;

    procedure GetKept(): Text
    begin
        exit(Tmp.Name);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Tmp.Validate(Name, xRec.Name);
        Tmp.Modify();
        Log.SetLast(xRec.Name);
    end;
}

// "NHM Own17" and "NHM Own18": a trigger writes the held (blank) value into a global of "NHM Log4" by a builtin that changes it
// in place (TextBuilder.Append, JsonObject.Add), next to a changing write of `Hits`.
tableextension 51117 "NHM Own17 Ext" extends "NHM Own17"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log4";
    begin
        Log.Note(xRec.Name);
    end;
}

tableextension 51118 "NHM Own18 Ext" extends "NHM Own18"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log4";
    begin
        Log.NoteJson(xRec.Name);
    end;
}

// "NHM Own19" to "NHM Own22" (review of PR 11045, rounds 4 and 5): next to `Log.SetLast(xRec.Name)`, which names the SingleInstance
// global `Last`, the trigger keeps the held value in a place the single instances do not name: a JsonObject of the extension
// changed through a call result, a List inside a List, a TextBuilder a procedure returns, or a temporary table another
// variable shares. A test reads the kept value: it must flag as on main.
tableextension 51119 "NHM Own19 Ext" extends "NHM Own19"
{
    var
        Kept: JsonObject;

    procedure GetJsonCount(): Integer
    begin
        exit(Kept.Keys().Count());
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Kept.AsToken().AsObject().Add('n', xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51120 "NHM Own20 Ext" extends "NHM Own20"
{
    var
        Nested: List of [List of [Text]];

    procedure Prime()
    var
        Inner: List of [Text];
    begin
        Nested.Add(Inner);
    end;

    procedure GetNestedCount(): Integer
    begin
        exit(Nested.Get(1).Count());
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Nested.Get(1).Add(xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51121 "NHM Own21 Ext" extends "NHM Own21"
{
    var
        Builder: TextBuilder;

    local procedure Buf(): TextBuilder
    begin
        exit(Builder);
    end;

    procedure GetBuilderLength(): Integer
    begin
        exit(Builder.Length());
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log3";
    begin
        Buf().Append(xRec.Name);
        Log.SetLast(xRec.Name);
    end;
}

tableextension 51122 "NHM Own22 Ext" extends "NHM Own22"
{
    var
        Kept: Record "NHM Own" temporary;

    procedure GetKeptName(): Text
    begin
        if Kept.Get(1) then
            exit(Kept.Name);
        exit('none');
    end;

    trigger OnBeforeInsert()
    var
        Alias: Record "NHM Own" temporary;
        Log: Codeunit "NHM Log3";
    begin
        Alias.Copy(Kept, true);
        Alias."Entry No." := 1;
        Alias.Name := xRec.Name;
        Alias.Insert();
        Log.SetLast(xRec.Name);
    end;
}

// "NHM Own23": a local temporary record takes a field write and an Insert of the held value (nothing shares it), next to
// `Log.SetLast(xRec.Name)`: any write into a temporary record counts as a write to an unknown place.
tableextension 51123 "NHM Own23 Ext" extends "NHM Own23"
{
    trigger OnBeforeInsert()
    var
        Alias: Record "NHM Own" temporary;
        Log: Codeunit "NHM Log3";
    begin
        Alias."Entry No." := 1;
        Alias.Name := xRec.Name;
        Alias.Insert();
        Log.SetLast(xRec.Name);
    end;
}

codeunit 51100 "NHM Tests"

{
    Subtype = Test;

    local procedure InsertRow()
    var
        Row: Record "NHM Own";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
    end;

    [Test]
    procedure Read_WrittenGlobal_Lines()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if StrLen(Log.GetLines()) = 0 then
            Error('lines');
    end;

    [Test]
    procedure Read_WrittenGlobal_Hits()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if Log.GetHits() = 0 then
            Error('hits');
    end;

    [Test]
    procedure Read_UnwrittenGlobal_Aux()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if Log.GetAux() <> '' then
            Error('aux');
    end;

    [Test]
    procedure Read_UnwrittenGlobal_Seen()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if Log.GetSeen() <> 0 then
            Error('seen');
    end;

    local procedure InsertRow2(Delete: Boolean)
    var
        Row: Record "NHM Own2";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Delete then
            Row.Delete(true);
    end;

    [Test]
    procedure Read_SameValueAssigned_BeforeInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(false);
        if Log.GetBeforeInsert() <> '' then
            Error('before insert');
    end;

    [Test]
    procedure Read_AfterTriggerGlobal_AfterInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(false);
        if Log.GetAfterInsert() <> 'a' then
            Error('after insert');
    end;

    [Test]
    procedure Read_EarlierTriggerGlobal_AfterDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetBeforeInsert() <> '' then
            Error('before insert');
    end;

    [Test]
    procedure Read_DeleteTriggerGlobal_AfterDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetBeforeDelete() <> 'd' then
            Error('before delete');
    end;

    [Test]
    procedure Read_ClearedEmptyGlobal()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetCleared() <> '' then
            Error('cleared');
    end;

    [Test]
    procedure Read_CompoundAddedZero()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetCount() <> 0 then
            Error('count');
    end;

    [Test]
    procedure Read_NeverWrittenText()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetNever() <> '' then
            Error('never');
    end;

    [Test]
    procedure Read_NeverWrittenInteger()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetQuiet() <> 0 then
            Error('quiet');
    end;

    [Test]
    procedure Read_ContainsKeyOnly()
    var
        Row: Record "NHM Own3";
        Log: Codeunit "NHM Log3";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetLast() <> '' then
            Error('last');
    end;

    [Test]
    procedure Read_CountOnly()
    var
        Row: Record "NHM Own4";
        Log: Codeunit "NHM Log3";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetLast() <> '' then
            Error('last');
    end;

    [Test]
    procedure Read_ContainsOnly()
    var
        Row: Record "NHM Own5";
        Log: Codeunit "NHM Log3";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetLast() <> '' then
            Error('last');
    end;

    [Test]
    procedure Read_ContainsKeyOnly_ExtGlobal()
    var
        Row: Record "NHM Own6";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> '' then
            Error('kept');
    end;

    [Test]
    procedure Read_CountOnly_ExtGlobal()
    var
        Row: Record "NHM Own7";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> '' then
            Error('kept');
    end;

    [Test]
    procedure Read_ContainsOnly_ExtGlobal()
    var
        Row: Record "NHM Own8";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> '' then
            Error('kept');
    end;

    [Test]
    procedure Read_SingleWrite_ExtGlobal()
    var
        Row: Record "NHM Own9";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> '' then
            Error('kept');
    end;

    [Test]
    procedure Read_TextBuilderAppend_ExtGlobal()
    var
        Row: Record "NHM Own10";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> 2 then
            Error('kept');
    end;

    [Test]
    procedure Read_JsonAdd_ExtGlobal()
    var
        Row: Record "NHM Own11";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> 1 then
            Error('kept');
    end;

    [Test]
    procedure Read_ListAliasLocal_ExtGlobal()
    var
        Row: Record "NHM Own12";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> 1 then
            Error('kept');
    end;

    [Test]
    procedure Read_ListAliasParameter_ExtGlobal()
    var
        Row: Record "NHM Own13";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> 1 then
            Error('kept');
    end;

    [Test]
    procedure Read_HttpHeadersAdd_ExtGlobal()
    var
        Row: Record "NHM Own14";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if not Row.GetKept() then
            Error('kept');
    end;

    [Test]
    procedure Read_XmlSetAttribute_ExtGlobal()
    var
        Row: Record "NHM Own15";
    begin
        Row.InitEl();
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if not Row.GetKept() then
            Error('kept');
    end;

    [Test]
    procedure Read_ValidateModify_ExtTempRecord()
    var
        Row: Record "NHM Own16";
    begin
        Row.InitTmp();
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKept() <> '' then
            Error('kept');
    end;

    [Test]
    procedure Read_BlankAppend_Written()
    var
        Row: Record "NHM Own17";
        Log: Codeunit "NHM Log4";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetBuilderLength() <> 0 then
            Error('written');
    end;

    [Test]
    procedure Read_BlankAppend_Quiet()
    var
        Row: Record "NHM Own17";
        Log: Codeunit "NHM Log4";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetQuiet() <> 0 then
            Error('quiet');
    end;

    [Test]
    procedure Read_BlankJsonAdd_Written()
    var
        Row: Record "NHM Own18";
        Log: Codeunit "NHM Log4";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetJsonCount() <> 1 then
            Error('written');
    end;

    [Test]
    procedure Read_BlankJsonAdd_Quiet()
    var
        Row: Record "NHM Own18";
        Log: Codeunit "NHM Log4";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetQuiet() <> 0 then
            Error('quiet');
    end;

    [Test]
    procedure Read_JsonOnCallResult_Kept()
    var
        Row: Record "NHM Own19";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetJsonCount() <> 1 then
            Error('kept');
    end;

    [Test]
    procedure Read_NestedListElement_Kept()
    var
        Row: Record "NHM Own20";
    begin
        Row.Prime();
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetNestedCount() <> 1 then
            Error('kept');
    end;

    [Test]
    procedure Read_BuilderFromProcedure_Kept()
    var
        Row: Record "NHM Own21";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetBuilderLength() <> 0 then
            Error('kept');
    end;

    [Test]
    procedure Read_SharedTempTable_Kept()
    var
        Row: Record "NHM Own22";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Row.GetKeptName() <> '' then
            Error('kept');
    end;

    [Test]
    procedure Read_LocalTempRecordWrite_Last()
    var
        Row: Record "NHM Own23";
        Log: Codeunit "NHM Log3";
    begin
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.GetLast() <> '' then
            Error('last');
    end;
}
