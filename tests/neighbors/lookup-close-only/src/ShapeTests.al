// Review round 1 of runner PR 11348 (objects: ShapeObjects.al).

codeunit 53810 "NB9 S01"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure NewRow_NoteTyped_NoKey_HostEmpty()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host.Note.SetValue('n');
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53811 "NB9 S02"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure NewRow_NoteTyped_NoKey_OtherRows()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'X1';
        HostRow.Insert(false);
        HostRow.Init();
        HostRow."No." := 'X2';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.New();
        Host.Note.SetValue('n');
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53812 "NB9 S03"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure NewRow_KeyThenNoteTyped()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host.Note.SetValue('n');
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53813 "NB9 S04"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NotEditable()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."NotEditable".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53814 "NB9 S05"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NotEnabled()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."NotEnabled".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53815 "NB9 S06"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_EnabledTrue()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."IsEnabled".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53816 "NB9 S07"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NotBlank_StoredRow()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host."NotBlankRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53817 "NB9 S08"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NotBlank_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host."NotBlankRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53818 "NB9 S09"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NotBlank_NewUntouched()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."NotBlankRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53819 "NB9 S10"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NoValidateNoTest()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."NoValidate".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53820 "NB9 S11"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_Numeric()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."NumericRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53821 "NB9 S12"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_InitValue()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."InitRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host.InitRef.Value() <> 'R1' then
            Error('the InitValue is gone');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53822 "NB9 S13"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_CaptionAndDataClassification()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Captioned".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53823 "NB9 S14"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_CharAllowed()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Allowed".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53824 "NB9 S15"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S Locked";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Repeater_NotEnabled()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53825 "NB9 S16"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Target_NonKeyField()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."NonKey".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53826 "NB9 S17"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Target_SecondaryKeyField()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."SecKey".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53827 "NB9 S18"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Target_TemporaryTable()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."TempRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look tmp")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53828 "NB9 S19"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Target_Code10Field()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."ShortRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53829 "NB9 S20"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventCounts()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if HostRow.Count() <> 0 then
            Error('Lookup() stored the row');
        Host.Close();
        if HostRow.Count() <> 1 then
            Error('the typed row was not stored at the close');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Seen.Mark(true);
    end;
}

codeunit 53830 "NB9 S21"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventReadsHost_NewRow()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if HostRow.Count() <> 0 then
            Error('Lookup() stored the row');
        Host.Close();
        if HostRow.Count() <> 1 then
            Error('the typed row was not stored at the close');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        if Host."No.".Value() <> 'N1' then
            Error('read');
    end;
}

codeunit 53831 "NB9 S22"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventSetsHost_StoredRow()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        HostRow.Get('H1');
        if HostRow.Note <> 't' then
            Error('the value was not saved');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53832 "NB9 S23"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventSetsHost_NewRow()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if not HostRow.Get('N1') then
            Error('the new row was not stored');
        if HostRow.Note <> '' then
            Error('the value was saved before the close');
        Host.Close();
        HostRow.Get('N1');
        if HostRow.Note <> 't' then
            Error('the value was not saved');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53833 "NB9 S24"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventSetsTheLookedUpField()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Ref.SetValue('R1');
    end;
}

codeunit 53834 "NB9 S25"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventReadsAnotherPage()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Other.OpenView();
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Other."No.".Value();
    end;
}

codeunit 53835 "NB9 S26"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventAsksTheHostPage()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Editable();
    end;
}

codeunit 53836 "NB9 S27"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventRunsPageOnItsTrap()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if HostRow.Count() <> 0 then
            Error('Lookup() stored the row');
        Host.Close();
        if HostRow.Count() <> 1 then
            Error('the typed row was not stored at the close');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Other.Trap();
        Page.Run(Page::"NB9 Other S List");
        if Other."No.".Value() <> '' then;
        Other.Close();
    end;
}

codeunit 53837 "NB9 S28"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventLeavesItsTrappedPageOpen()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Other.Trap();
        Page.Run(Page::"NB9 Other S List");
    end;
}

codeunit 53838 "NB9 S29"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventSetsOnItsTrappedPage()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Other.Trap();
        Page.Run(Page::"NB9 Other S List");
        Other.Note.SetValue('x');
        Other.Close();
    end;
}

codeunit 53839 "NB9 S30"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_EventSetsHost_UntouchedNewRow()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53860 "NB9 S51"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_SetsTheKey_StoredRow()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host."No.".SetValue('H2');
    end;
}

codeunit 53861 "NB9 S52"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_SetsTheKey_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host."No.".SetValue('N2');
    end;
}

codeunit 53862 "NB9 S53"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Two List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_HalfTypedTwoFieldKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53863 "NB9 S54"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Sec List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_SetsASecondaryKeyField()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Sorting.SetValue('t');
    end;
}

codeunit 53864 "NB9 S55"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Val List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_SetsAFieldWithOnValidate()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Checked.SetValue('t');
    end;
}

codeunit 53865 "NB9 S56"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Val List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_SetsBesideAFieldWithOnValidate()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53866 "NB9 S57"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S Twice";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_SetsTheSecondControlOfTheField()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.RefAgain.SetValue('R1');
    end;
}

codeunit 53867 "NB9 S58"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NoTest_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host."NoValidate".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53868 "NB9 S59"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_ValidateOnly_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host."ValidateOnly".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53869 "NB9 S60"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_Numeric_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host."NumericRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53870 "NB9 S61"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_TestTableRelationAlone()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host."TestOnly".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53871 "NB9 S62"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_TwoProperties()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        Host."NotBlankLocked".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53872 "NB9 S63"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_ExplicitDefaults_Untouched()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Defaults".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53873 "NB9 S64"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_NotBlank_HoldsAValue()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.NotBlankRef := 'R1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host."NotBlankRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53874 "NB9 S65"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_Numeric_HoldsAValue()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.NumericRef := 'R1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host."NumericRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53875 "NB9 S66"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_InitValue_StoredHoldsIt()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.InitRef := 'R1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host."InitRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53876 "NB9 S67"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_InitValue_StoredBlank()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.InitRef := '';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host."InitRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53877 "NB9 S68"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Field_InitValue_HoldsAnother()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host S";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.InitRef := 'R9';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host."InitRef".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53880 "NB9 S71"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VRef List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnValidateSetsTheLookedUpField_Stored()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VRef";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53881 "NB9 S72"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VKey List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnValidateSetsTheKey_Stored()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VKey";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53882 "NB9 S73"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VOth List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnValidateSetsAnotherField_Stored()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VOth";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53883 "NB9 S74"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VRef List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnValidateSetsTheLookedUpField_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VRef";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53884 "NB9 S75"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VKey List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnValidateSetsTheKey_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VKey";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53885 "NB9 S76"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VOth List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnValidateSetsAnotherField_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VOth";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53886 "NB9 S77"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Ins List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnInsertSetsTheLookedUpField_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host Ins";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53887 "NB9 S78"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Mod List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_TableWithOnModify_Stored()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host Mod";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53888 "NB9 S79"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VSub List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ValidateSubscriber_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VSub";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53889 "NB9 S80"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host VExt List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ExtensionValidateTrigger_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host VExt";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53890 "NB9 S81"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host Ctl List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ControlOnValidate_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host Ctl";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53891 "NB9 S82"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host PIns List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_PageOnInsertRecord_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host PIns";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;
}

codeunit 53892 "NB9 S83"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host PVar List";
        Work: Codeunit "NB9 Work";
        Other: TestPage "NB9 Other S List";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_PageVariableOnValidate_NewTypedKey()
    var
        Rel: Record "NB9 Rel s2";
        TempRel: Record "NB9 Rel tmp";
        HostRow: Record "NB9 Host PVar";
    begin
        Seen.Take();
        Rel.DeleteAll();
        HostRow.DeleteAll();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Alt := 'A1';
        Rel.Sec := 'S1';
        Rel.Short := 'H1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host."Ref".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s2")
    begin
        Seen.Mark(true);
        Work.Raise();
        LookupPage.Close();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Vari.SetValue('t');
    end;
}
