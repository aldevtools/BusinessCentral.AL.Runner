codeunit 50150 "NB SVD Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Typed: Text;
        Seen: Text;
        Ctl: Integer;

    local procedure Seed()
    var
        Project: Record "NB SVD Project";
        Num: Record "NB SVD Num";
        Cap: Record "NB SVD CapML";
    begin
        Project.DeleteAll();
        Num.DeleteAll();
        Cap.DeleteAll();
        Add('PRJ-001', 'Shared', true);
        Add('PRJ-002', 'Shared', true);
        Add('1234', 'Num', true);
        Add('ABC', 'Other', true);
        Add('XYA', 'Hidden', false);
        Add('XYZ', 'Hidden', false);
        Num."Code" := '5';
        Num.Insert();
        Num."Code" := '12';
        Num.Insert();
        Num."Code" := '123';
        Num.Insert();
        Cap."Code" := 'ML1';
        Cap.Insert();
    end;

    local procedure Add(C: Code[20]; N: Text[30]; A: Boolean)
    var
        Project: Record "NB SVD Project";
    begin
        Project."Code" := C;
        Project.Name := N;
        Project.Active := A;
        Project.Insert();
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Outcome(Ok: Boolean): Text
    begin
        if Ok then
            exit('ok');
        exit('E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;


    [TryFunction]
    local procedure TryConfirm(var TP: TestPage "NB SVD Confirm")
    begin
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadConfirm(var TP: TestPage "NB SVD Confirm"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HConfirm(var TP: TestPage "NB SVD Confirm")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryConfirm(TP)) + ' value=[' + ReadConfirm(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Yes().Invoke();
    end;

    local procedure RunConfirm(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVD Confirm";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure OpenConfirm(Entry: Text): Text
    var
        TP: TestPage "NB SVD Confirm";
    begin
        Seed();
        Ctl := 0;
        Typed := Entry;
        TP.OpenEdit();
        ClearLastError();
        Seen := 'set=' + Outcome(TryConfirm(TP)) + ' value=[' + ReadConfirm(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Empty()
    begin
        Same(RunConfirm(0, ''), 'set=ok value=[] validated=1 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Exact()
    begin
        Same(RunConfirm(0, 'PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_OtherCase()
    begin
        Same(RunConfirm(0, 'prj-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PrefixTwo()
    begin
        Same(RunConfirm(0, 'PRJ'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PrefixOne()
    begin
        Same(RunConfirm(0, 'PRJ-00'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NoRow()
    begin
        Same(RunConfirm(0, 'ZZZ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NumExact()
    begin
        Same(RunConfirm(0, '1234'), 'set=ok value=[1234] validated=1 readback=[1234]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NumPrefix()
    begin
        Same(RunConfirm(0, '12'), 'set=ok value=[1234] validated=1 readback=[1234]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NumNoRow()
    begin
        Same(RunConfirm(0, '99'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Padded()
    begin
        Same(RunConfirm(0, 'PRJ-001 '), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_TooLong()
    begin
        Same(RunConfirm(0, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 20 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Blank()
    begin
        Same(RunConfirm(0, '  '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SpaceOne()
    begin
        Same(RunConfirm(0, ' '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PadLead()
    begin
        Same(RunConfirm(0, ' PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PadTrail2()
    begin
        Same(RunConfirm(0, 'PRJ-001  '), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PadLeadPrefix()
    begin
        Same(RunConfirm(0, ' PRJ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PadTrailPrefix()
    begin
        Same(RunConfirm(0, 'PRJ '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PadNoRow()
    begin
        Same(RunConfirm(0, ' ZZZ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyEmpty()
    begin
        Same(RunConfirm(1, ''), 'set=ok value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyExact()
    begin
        Same(RunConfirm(1, 'PRJ-001'), 'set=ok value=[PRJ-001] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyLower()
    begin
        Same(RunConfirm(1, 'prj-002'), 'set=ok value=[PRJ-002] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyPrefix()
    begin
        Same(RunConfirm(1, 'PRJ'), 'set=ok value=[PRJ-001] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyNoRow()
    begin
        Same(RunConfirm(1, 'ZZZ'), 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltInside()
    begin
        Same(RunConfirm(2, 'PRJ-001'), 'set=ok value=[PRJ-001] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltInsideLower()
    begin
        Same(RunConfirm(2, 'prj-001'), 'set=ok value=[PRJ-001] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltPrefixInside()
    begin
        Same(RunConfirm(2, 'PRJ-00'), 'set=ok value=[PRJ-001] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltOutsideExact()
    begin
        Same(RunConfirm(2, 'XYZ'), 'set=ok value=[XYZ] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltOutsideLower()
    begin
        Same(RunConfirm(2, 'xyz'), 'set=ok value=[xyz] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltOutsidePrefix()
    begin
        Same(RunConfirm(2, 'XY'), 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''XY'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltNoRow()
    begin
        Same(RunConfirm(2, 'ZZZ'), 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_FiltEmpty()
    begin
        Same(RunConfirm(2, ''), 'set=ok value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NameEmpty()
    begin
        Same(RunConfirm(3, ''), 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVD Project'' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NameExact()
    begin
        Same(RunConfirm(3, 'Shared'), 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVD Project'' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NameNoRow()
    begin
        Same(RunConfirm(3, 'ZZZ'), 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVD Project'' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SqlEmpty()
    begin
        Same(RunConfirm(4, ''), 'set=ok value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SqlExact()
    begin
        Same(RunConfirm(4, '5'), 'set=ok value=[5] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SqlPrefix()
    begin
        Same(RunConfirm(4, '1'), 'set=ok value=[12] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SqlNoRow()
    begin
        Same(RunConfirm(4, '9'), 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVD Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SqlLeadZero()
    begin
        Same(RunConfirm(4, '05'), 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVD Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_SqlLetters()
    begin
        Same(RunConfirm(4, 'a'), 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVD Num does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CapEmpty()
    begin
        Same(RunConfirm(5, ''), 'set=ok value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CapExact()
    begin
        Same(RunConfirm(5, 'ML1'), 'set=ok value=[ML1] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CapLower()
    begin
        Same(RunConfirm(5, 'ml1'), 'set=ok value=[ML1] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CapPrefix()
    begin
        Same(RunConfirm(5, 'ML'), 'set=ok value=[ML1] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CapNoRow()
    begin
        Same(RunConfirm(5, 'ZZZ'), 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [TryFunction]
    local procedure TryStandard(var TP: TestPage "NB SVD Standard")
    begin
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadStandard(var TP: TestPage "NB SVD Standard"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HStandard(var TP: TestPage "NB SVD Standard")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryStandard(TP)) + ' value=[' + ReadStandard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.OK().Invoke();
    end;

    local procedure RunStandard(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVD Standard";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure OpenStandard(Entry: Text): Text
    var
        TP: TestPage "NB SVD Standard";
    begin
        Seed();
        Ctl := 0;
        Typed := Entry;
        TP.OpenEdit();
        ClearLastError();
        Seen := 'set=' + Outcome(TryStandard(TP)) + ' value=[' + ReadStandard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Empty()
    begin
        Same(RunStandard(0, ''), 'set=ok value=[] validated=1 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Exact()
    begin
        Same(RunStandard(0, 'PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_NoRow()
    begin
        Same(RunStandard(0, 'ZZZ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Blank()
    begin
        Same(RunStandard(0, '  '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_PadLead()
    begin
        Same(RunStandard(0, ' PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [TryFunction]
    local procedure TryNavigate(var TP: TestPage "NB SVD Navigate")
    begin
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadNavigate(var TP: TestPage "NB SVD Navigate"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HNavigate(var TP: TestPage "NB SVD Navigate")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryNavigate(TP)) + ' value=[' + ReadNavigate(TP) + '] validated=' + TP.ValidatedCtl.Value();
        
    end;

    local procedure RunNavigate(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVD Navigate";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure OpenNavigate(Entry: Text): Text
    var
        TP: TestPage "NB SVD Navigate";
    begin
        Seed();
        Ctl := 0;
        Typed := Entry;
        TP.OpenEdit();
        ClearLastError();
        Seen := 'set=' + Outcome(TryNavigate(TP)) + ' value=[' + ReadNavigate(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Empty()
    begin
        Same(RunNavigate(0, ''), 'set=ok value=[] validated=1 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Exact()
    begin
        Same(RunNavigate(0, 'PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_NoRow()
    begin
        Same(RunNavigate(0, 'ZZZ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Blank()
    begin
        Same(RunNavigate(0, '  '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_PadLead()
    begin
        Same(RunNavigate(0, ' PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [TryFunction]
    local procedure TryCard(var TP: TestPage "NB SVD Card")
    begin
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadCard(var TP: TestPage "NB SVD Card"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HCard(var TP: TestPage "NB SVD Card")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryCard(TP)) + ' value=[' + ReadCard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.OK().Invoke();
    end;

    local procedure RunCard(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVD Card";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure OpenCard(Entry: Text): Text
    var
        TP: TestPage "NB SVD Card";
    begin
        Seed();
        Ctl := 0;
        Typed := Entry;
        TP.OpenEdit();
        ClearLastError();
        Seen := 'set=' + Outcome(TryCard(TP)) + ' value=[' + ReadCard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Empty()
    begin
        Same(RunCard(0, ''), 'set=ok value=[] validated=1 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Exact()
    begin
        Same(RunCard(0, 'PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_OtherCase()
    begin
        Same(RunCard(0, 'prj-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_PrefixTwo()
    begin
        Same(RunCard(0, 'PRJ'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_NoRow()
    begin
        Same(RunCard(0, 'ZZZ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_NumPrefix()
    begin
        Same(RunCard(0, '12'), 'set=ok value=[1234] validated=1 readback=[1234]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Padded()
    begin
        Same(RunCard(0, 'PRJ-001 '), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_TooLong()
    begin
        Same(RunCard(0, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 20 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Blank()
    begin
        Same(RunCard(0, '  '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_SpaceOne()
    begin
        Same(RunCard(0, ' '), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_PadLead()
    begin
        Same(RunCard(0, ' PRJ-001'), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_PadTrail2()
    begin
        Same(RunCard(0, 'PRJ-001  '), 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_PadLeadPrefix()
    begin
        Same(RunCard(0, ' PRJ'), 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVD Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_KeyLower()
    begin
        Same(RunCard(1, 'prj-002'), 'set=ok value=[PRJ-002] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_FiltInsideLower()
    begin
        Same(RunCard(2, 'prj-001'), 'set=ok value=[PRJ-001] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_FiltOutsideLower()
    begin
        Same(RunCard(2, 'xyz'), 'set=ok value=[xyz] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_NameExact()
    begin
        Same(RunCard(3, 'Shared'), 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVD Project'' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_SqlExact()
    begin
        Same(RunCard(4, '5'), 'set=ok value=[5] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_SqlPrefix()
    begin
        Same(RunCard(4, '1'), 'set=ok value=[12] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_SqlNoRow()
    begin
        Same(RunCard(4, '9'), 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVD Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_SqlLeadZero()
    begin
        Same(RunCard(4, '05'), 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVD Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_SqlLetters()
    begin
        Same(RunCard(4, 'a'), 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVD Num does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_CapExact()
    begin
        Same(RunCard(5, 'ML1'), 'set=ok value=[ML1] validated=0 readback=[]');
    end;

}