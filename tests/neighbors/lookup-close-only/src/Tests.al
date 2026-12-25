// One test per fact, see Objects.al.

codeunit 53700 "NB9 T01"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Bare_NewUntouched()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53701 "NB9 T02"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Bare_NewTypedKey()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Key A".SetValue('K1');
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 1 then
            Error('the typed row was not stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53702 "NB9 T03"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Bare_Rows3()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R2';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R3';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53703 "NB9 T04"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Bare_Rows60()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R2';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R3';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R4';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R5';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R6';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R7';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R8';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R9';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R10';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R11';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R12';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R13';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R14';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R15';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R16';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R17';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R18';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R19';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R20';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R21';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R22';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R23';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R24';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R25';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R26';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R27';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R28';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R29';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R30';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R31';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R32';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R33';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R34';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R35';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R36';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R37';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R38';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R39';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R40';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R41';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R42';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R43';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R44';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R45';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R46';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R47';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R48';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R49';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R50';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R51';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R52';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R53';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R54';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R55';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R56';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R57';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R58';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R59';
        Rel.Insert(false);
        Rel.Init();
        Rel."No." := 'R60';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53704 "NB9 T05"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Bare_HandlerCallsAfterClose()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        LookupPage.Close();
        Seen.Mark(true);
    end;
}

codeunit 53705 "NB9 T06"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure NoCardPageId()
    var
        Rel: Record "NB9 Rel n";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R n".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R n".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look n")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53706 "NB9 T07"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure ActionsViewsCardCode()
    var
        Rel: Record "NB9 Rel a";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R a".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R a".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look a")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53707 "NB9 T08"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure RelatedTableCode()
    var
        Rel: Record "NB9 Rel t";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R t".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R t".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look t")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53708 "NB9 T09"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure PageExtensionAddsField()
    var
        Rel: Record "NB9 Rel e";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R e".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R e".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look e")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53709 "NB9 T10"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure FlowFieldAndHiddenControl()
    var
        Rel: Record "NB9 Rel f";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R f".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R f".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look f")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53710 "NB9 T11"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostVisibleOnOpenPageFlowFields()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 HostF";
        Host: TestPage "NB9 Host R";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53711 "NB9 T12"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostRealLike_ActionsCard()
    var
        Rel: Record "NB9 Rel a";
        HostRow: Record "NB9 HostF";
        Host: TestPage "NB9 Host R";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R a".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R a".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look a")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53712 "NB9 T13"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostRealLike_TableCode()
    var
        Rel: Record "NB9 Rel t";
        HostRow: Record "NB9 HostF";
        Host: TestPage "NB9 Host R";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R t".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R t".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look t")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53713 "NB9 T14"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure TwoFieldKey_First()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 HostK";
        Host: TestPage "NB9 Host K";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Key A".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."Key A".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53714 "NB9 T15"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure TwoFieldKey_Second()
    var
        Rel: Record "NB9 Rel n";
        HostRow: Record "NB9 HostK";
        Host: TestPage "NB9 Host K";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."Key B".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."Key B".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look n")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53715 "NB9 T16"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OnAfterGetCurrRecord()
    var
        Rel: Record "NB9 Rel g";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R g".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look g")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53716 "NB9 T17"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OnOpenPage()
    var
        Rel: Record "NB9 Rel o";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R o".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look o")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53717 "NB9 T18"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OnAfterGetRecord()
    var
        Rel: Record "NB9 Rel r";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R r".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look r")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53718 "NB9 T19"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OnQueryClosePage()
    var
        Rel: Record "NB9 Rel q";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R q".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look q")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53719 "NB9 T20"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OnClosePage()
    var
        Rel: Record "NB9 Rel c";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R c".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look c")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53720 "NB9 T21"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OnInit()
    var
        Rel: Record "NB9 Rel i";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R i".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look i")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53721 "NB9 T22"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_ExtensionOnOpenPage()
    var
        Rel: Record "NB9 Rel x";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R x".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look x")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53722 "NB9 T23"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_NotEditableFalse()
    var
        Rel: Record "NB9 Rel u";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R u".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look u")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53723 "NB9 T24"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_Part()
    var
        Rel: Record "NB9 Rel p";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R p".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look p")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53724 "NB9 T25"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_VariableControl()
    var
        Rel: Record "NB9 Rel v";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R v".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look v")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53725 "NB9 T26"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_ExtensionAction()
    var
        Rel: Record "NB9 Rel m";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R m".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look m")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53726 "NB9 T27"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_OtherPageProperty()
    var
        Rel: Record "NB9 Rel d";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R d".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look d")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53727 "NB9 T28"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_VisibleFieldWithTrigger()
    var
        Rel: Record "NB9 Rel w";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R w".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look w")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53728 "NB9 T29"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Page_SubscriberOnOpenPage()
    var
        Rel: Record "NB9 Rel s";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R s".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look s")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53729 "NB9 T30"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Host_PageExtension()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host X";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53730 "NB9 T31"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Host_Subscriber()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host S";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53731 "NB9 T32"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Host_OpenView()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenView();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53732 "NB9 T33"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Refused_Host_OpenNew()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenNew();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53733 "NB9 T34"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsRelatedRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Ins();
        LookupPage.Close();
    end;
}

codeunit 53734 "NB9 T35"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ModifiesRelatedRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Change();
        LookupPage.Close();
    end;
}

codeunit 53735 "NB9 T36"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_DeletesRelatedRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Del();
        LookupPage.Close();
    end;
}

codeunit 53736 "NB9 T37"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsHostRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.HostIns();
        LookupPage.Close();
    end;
}

codeunit 53737 "NB9 T38"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_Commits()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.DoCommit();
        LookupPage.Close();
    end;
}

codeunit 53738 "NB9 T39"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsTwoCallsDeep()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Deep();
        LookupPage.Close();
    end;
}

codeunit 53739 "NB9 T40"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsThenDeletes()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.InsDel();
        LookupPage.Close();
    end;
}

codeunit 53740 "NB9 T41"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsAfterClose()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
        Eff.Ins();
    end;
}

codeunit 53741 "NB9 T42"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ReadsRelatedRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Read();
        LookupPage.Close();
    end;
}

codeunit 53742 "NB9 T43"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle,HandleMsg')]
    procedure Callee_Message()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Say();
        LookupPage.Close();
    end;

    [MessageHandler]
    procedure HandleMsg(Msg: Text[1024])
    begin
    end;
}

codeunit 53743 "NB9 T44"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_PublisherWithSubscriberChangingRelatedRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Publish();
        LookupPage.Close();
    end;
}

codeunit 53744 "NB9 T45"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_CodeunitRunChangingRelatedRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.RunOther();
        LookupPage.Close();
    end;
}

codeunit 53745 "NB9 T46"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_KeepsValueInCodeunit()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Store();
        LookupPage.Close();
    end;
}

codeunit 53746 "NB9 T47"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsTempRecord()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Eff.Temp();
        LookupPage.Close();
    end;
}

codeunit 53747 "NB9 T48"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_Returns()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
    end;
}

codeunit 53748 "NB9 T49"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_Ok()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.OK().Invoke();
    end;
}

codeunit 53749 "NB9 T50"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_Cancel()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Cancel().Invoke();
    end;
}

codeunit 53750 "NB9 T51"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_GoToKeyOk()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.GoToKey('R1');
        LookupPage.OK().Invoke();
    end;
}

codeunit 53751 "NB9 T52"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_ReadsBeforeClose()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Keep(LookupPage."No.".Value());
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53752 "NB9 T53"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_ReadsAfterClose()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
        Seen.Keep(LookupPage."No.".Value());
    end;
}

codeunit 53753 "NB9 T54"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_ClosesTwice()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
        LookupPage.Close();
    end;
}

codeunit 53754 "NB9 T55"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Handler_CloseInBranch()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        if Seen.Take() then
            LookupPage.Close();
    end;
}

codeunit 53755 "NB9 T56"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ErrorsBeforeClose()
    var
        Rel: Record "NB9 Rel b";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Eff.Fail();
        LookupPage.Close();
    end;
}

codeunit 53756 "NB9 T57"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_InsertsThenErrorsBeforeClose()
    var
        Rel: Record "NB9 Rel b";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Eff.Ins();
        Eff.Fail();
        LookupPage.Close();
    end;
}

codeunit 53757 "NB9 T58"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Eff: Codeunit "NB9 Eff";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_ErrorsAfterClose()
    var
        Rel: Record "NB9 Rel b";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        LookupPage.Close();
        Eff.Fail();
    end;
}

codeunit 53758 "NB9 T59"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure ControlOwnTableRelation()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R ctl".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R ctl".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53759 "NB9 T60"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure ConditionalTableRelation()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R if".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R if".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53760 "NB9 T61"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure WhereTableRelation()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R wh".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R wh".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53761 "NB9 T62"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure ModifySetTableRelation()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host M";
        Host: TestPage "NB9 Host M P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R md".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R md".Value() <> '' then
            Error('the lookup changed the field');
        Host.Close();
        if HostRow.Count() <> 0 then
            Error('an untouched new row was stored');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53762 "NB9 T63"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";

    [Test]
    [HandlerFunctions('Handle')]
    procedure LocalProcedureSetsHostValue()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Touch();
        LookupPage.Close();
    end;

    local procedure Touch()
    begin
        Host."Key A".SetValue('K');
    end;
}

codeunit 53763 "NB9 T64"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";

    [Test]
    [HandlerFunctions('Handle')]
    procedure LocalProcedureClosesHost()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Shut();
        LookupPage.Close();
    end;

    local procedure Shut()
    begin
        Host.Close();
    end;
}

codeunit 53764 "NB9 T65"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Trigger";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostWithAnotherPageTrigger()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53765 "NB9 T66"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Temp";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostWithTemporarySource()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53766 "NB9 T67"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Part";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostWithPart()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53767 "NB9 T68"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Action";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostWithAction()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53768 "NB9 T69"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Property";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostWithAnotherProperty()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53769 "NB9 T70"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H NotEditable";

    [Test]
    [HandlerFunctions('Handle')]
    procedure LookedUpControlNotEditable()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53770 "NB9 T71"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Outside";

    [Test]
    [HandlerFunctions('Handle')]
    procedure LookedUpControlOutsideARepeater()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53771 "NB9 T72"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 H Other Trigger";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostControlWithATrigger()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53772 "NB9 T73"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";

    [Test]
    [HandlerFunctions('Handle')]
    procedure IntegerField()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Seen.Mark(false);
        Host.OpenEdit();
        Host."R int".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look int")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53773 "NB9 T74"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";

    [Test]
    [HandlerFunctions('Handle')]
    procedure Code10Field()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R c10".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53774 "NB9 T75"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeSetsIsolatedStorage()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Storage();
        LookupPage.Close();
    end;
}

codeunit 53775 "NB9 T76"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeInsertsNumberSequence()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Numbers();
        LookupPage.Close();
    end;
}

codeunit 53776 "NB9 T77"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeBindsSubscription()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Bind();
        LookupPage.Close();
    end;
}

codeunit 53777 "NB9 T78"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeSetsWorkDate()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Day();
        LookupPage.Close();
    end;
}

codeunit 53778 "NB9 T79"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeSetsLanguage()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Language();
        LookupPage.Close();
    end;
}

codeunit 53779 "NB9 T80"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeCatchesAnError()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Caught();
        LookupPage.Close();
    end;
}

codeunit 53780 "NB9 T81"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";
        Fact: TestPage "NB9 Host Fact";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeTakesATrap()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Fact.Trap();
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Trapped();
        LookupPage.Close();
    end;
}

codeunit 53781 "NB9 T82"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeDrawsRandom()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Draw();
        LookupPage.Close();
    end;
}

codeunit 53782 "NB9 T83"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeClearsLastError()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        asserterror Error('before');
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.Forget();
        LookupPage.Close();
    end;
}
codeunit 53783 "NB9 T84"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Count: Codeunit "NB9 Count";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeTakesItsOwnTrap()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Count.OwnTrap();
        LookupPage.Close();
    end;
}
codeunit 53784 "NB9 T85"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Host: TestPage "NB9 Host P";
        Numbers: Record "NB9 Rel int";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeIsATableProcedure()
    var
        Rel: Record "NB9 Rel b";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Numbers.Note();
        LookupPage.Close();
    end;
}

codeunit 53785 "NB9 T86"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure RelationWithoutAFieldName()
    var
        Rel: Record "NB9 Rel b";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R nf".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R nf".Value() <> '' then
            Error('the lookup changed the field');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53786 "NB9 T87"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostTableWithAnExtension()
    var
        Rel: Record "NB9 Rel b";
        Host: TestPage "NB9 Host Ext P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53787 "NB9 T88"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostTableWithASubscriber()
    var
        Rel: Record "NB9 Rel b";
        Host: TestPage "NB9 Host Sub P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
        if Host."R b".Value() <> '' then
            Error('the lookup changed the field');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53788 "NB9 T89"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure HostTableIsTemporary()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 H Tmp Table";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53789 "NB9 T90"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure LookedUpFieldIsAFlowFilter()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R ff".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53790 "NB9 T91"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure StoredRowWithAnUnsavedChange()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        HostRow."Key A" := 'H1';
        HostRow.Insert(false);
        Host.GoToKey('H1');
        Host.Note.SetValue('x');
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53791 "NB9 T92"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure PageNotEditableAtRunTime()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 H Locked";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}

codeunit 53792 "NB9 T93"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";
        Self: Codeunit "NB9 T93";

    [Test]
    [HandlerFunctions('Handle')]
    procedure CalleeOnAVariableOfTheTestCodeunit()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        Self.Touch();
        LookupPage.Close();
    end;

    procedure Touch()
    begin
    end;
}

codeunit 53793 "NB9 T94"
{
    Subtype = Test;

    var
        Seen: Codeunit "NB9 Seen";

    [Test]
    [HandlerFunctions('Handle')]
    procedure UntouchedStoredRow()
    var
        Rel: Record "NB9 Rel b";
        HostRow: Record "NB9 Host";
        Host: TestPage "NB9 Host P";
    begin
        Seen.Take();
        Rel.Init();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        HostRow."Key A" := 'H1';
        HostRow.Insert(false);
        Host.GoToKey('H1');
        Host."R b".Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var LookupPage: TestPage "NB9 Look b")
    begin
        Seen.Mark(true);
        LookupPage.Close();
    end;
}
