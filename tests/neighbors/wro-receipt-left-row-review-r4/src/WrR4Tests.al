codeunit 50120 "WR4 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "WR4 Log";
        Out: Text;
        Step: Text;

    [Test]
    [HandlerFunctions('CardRepHandler')]
    procedure CardRep_stay_true()
    begin
        Cell(Page::"WR4 Card Rep", 'B2', 'update', 'open=B2:B2 B3 B2|val=B2:B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('CardRepHandler')]
    procedure CardRep_next_true()
    begin
        Cell(Page::"WR4 Card Rep", 'B1', 'next update', 'open=B1:B1 B2 B3 B1|val=B2:B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('CardRepHandler')]
    procedure CardRep_prev_true()
    begin
        Cell(Page::"WR4 Card Rep", 'B3', 'prev update', 'open=B3:B3|val=B2:B2 B3 B2 B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('CardRepHandler')]
    procedure Typed_CardRep_next_prev()
    begin
        Cell(Page::"WR4 Card Rep", 'B1', 'typed', 'open=B1:B1 B2 B3 B1|typed=X/Y|at=B1/B1:|end=');
    end;

    [Test]
    [HandlerFunctions('CardRepHandler')]
    procedure Write_CardRep_next()
    begin
        Cell(Page::"WR4 Card Rep", 'B1', 'next write', 'open=B1:B1 B2 B3 B1|write=No/Yes|at=B2/B1:|end=');
    end;

    [Test]
    [HandlerFunctions('CardPlainHandler')]
    procedure CardPlain_stay_true()
    begin
        Cell(Page::"WR4 Card Plain", 'B2', 'update', 'open=B2:B2|val=B2:B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('CardPlainHandler')]
    procedure CardPlain_next_true()
    begin
        Cell(Page::"WR4 Card Plain", 'B1', 'next update', 'open=B1:B1|val=B2:B2 B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('CardPlainHandler')]
    procedure CardPlain_prev_true()
    begin
        Cell(Page::"WR4 Card Plain", 'B3', 'prev update', 'open=B3:B3|val=B2:B2 B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('CardPlainHandler')]
    procedure Typed_CardPlain_next_prev()
    begin
        Cell(Page::"WR4 Card Plain", 'B1', 'typed', 'open=B1:B1|typed=X/Y|at=B1/B1:B2 B1|end=');
    end;

    [Test]
    [HandlerFunctions('CardPlainHandler')]
    procedure Write_CardPlain_next()
    begin
        Cell(Page::"WR4 Card Plain", 'B1', 'next write', 'open=B1:B1|write=No/Yes|at=B2/B2:B2|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusRepHandler')]
    procedure LPlusRep_stay_true()
    begin
        Cell(Page::"WR4 LPlus Rep", 'B2', 'update', 'open=B2:B2 B3 B2|val=B2:B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusRepHandler')]
    procedure LPlusRep_next_true()
    begin
        Cell(Page::"WR4 LPlus Rep", 'B1', 'next update', 'open=B1:B1 B2 B3 B1|val=B2:B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusRepHandler')]
    procedure LPlusRep_prev_true()
    begin
        Cell(Page::"WR4 LPlus Rep", 'B3', 'prev update', 'open=B3:B3|val=B2:B2 B3 B2 B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusRepHandler')]
    procedure Typed_LPlusRep_next_prev()
    begin
        Cell(Page::"WR4 LPlus Rep", 'B1', 'typed', 'open=B1:B1 B2 B3 B1|typed=X/Y|at=B1/B1:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusRepHandler')]
    procedure Write_LPlusRep_next()
    begin
        Cell(Page::"WR4 LPlus Rep", 'B1', 'next write', 'open=B1:B1 B2 B3 B1|write=No/Yes|at=B2/B1:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusPlainHandler')]
    procedure LPlusPlain_stay_true()
    begin
        Cell(Page::"WR4 LPlus Plain", 'B2', 'update', 'open=B2:B2|val=B2:B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusPlainHandler')]
    procedure LPlusPlain_next_true()
    begin
        Cell(Page::"WR4 LPlus Plain", 'B1', 'next update', 'open=B1:B1|val=B2:B2 B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusPlainHandler')]
    procedure LPlusPlain_prev_true()
    begin
        Cell(Page::"WR4 LPlus Plain", 'B3', 'prev update', 'open=B3:B3|val=B2:B2 B2|at=B2/B2:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusPlainHandler')]
    procedure Typed_LPlusPlain_next_prev()
    begin
        Cell(Page::"WR4 LPlus Plain", 'B1', 'typed', 'open=B1:B1|typed=X/Y|at=B1/B1:B2 B1|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusPlainHandler')]
    procedure Write_LPlusPlain_next()
    begin
        Cell(Page::"WR4 LPlus Plain", 'B1', 'next write', 'open=B1:B1|write=No/Yes|at=B2/B2:B2|end=');
    end;

    [Test]
    [HandlerFunctions('CardNewHandler')]
    procedure New_CardNew_next()
    begin
        Cell(Page::"WR4 Card New", 'B1', 'next', 'open=B1:B1 B2 B3 B1|at=B2/B1:|end=');
    end;

    [Test]
    [HandlerFunctions('CardNewHandler')]
    procedure New_CardNew_prev()
    begin
        Cell(Page::"WR4 Card New", 'B3', 'prev', 'open=B3:B3|at=B2/B2:B2 B3 B2|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusNewHandler')]
    procedure New_LPlusNew_next()
    begin
        Cell(Page::"WR4 LPlus New", 'B1', 'next', 'open=B1:B1 B2 B3 B1|at=B2/B1:|end=');
    end;

    [Test]
    [HandlerFunctions('LPlusNewHandler')]
    procedure New_LPlusNew_prev()
    begin
        Cell(Page::"WR4 LPlus New", 'B3', 'prev', 'open=B3:B3|at=B2/B2:B2 B3 B2|end=');
    end;

    local procedure Cell(PageId: Integer; Start: Text; NewStep: Text; Expected: Text)
    var
        TempLine: Record "WR4 Line" temporary;
        Doc: Integer;
        N: Integer;
    begin
        for Doc := 1 to 2 do
            for N := 1 to 3 do begin
                TempLine.Init();
                TempLine."Document No." := 'P' + Format(Doc);
                TempLine."Line No." := N * 10000;
                TempLine.Tag := CopyStr('AB', Doc, 1) + Format(N);
                TempLine.Insert();
            end;
        TempLine.SetRange("Document No.", 'P2');
        TempLine.SetRange(Tag, Start);
        TempLine.FindFirst();
        TempLine.SetRange(Tag);
        Out := '';
        Step := NewStep;
        Log.Take();
        Page.RunModal(PageId, TempLine);
        Out += '|end=' + Log.Take();
        if Out <> Expected then
            Error('GOT %1#', Out);
    end;

    [ModalPageHandler]
    procedure CardRepHandler(var P: TestPage "WR4 Card Rep")
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        case true of
            Step.StartsWith('next'):
                P.Next();
            Step.StartsWith('prev'):
                P.Previous();
            Step = 'typed':
                begin
                    P.OrderNoFld.SetValue('X');
                    P.Next();
                    P.OtherFld.SetValue('Y');
                    P.Previous();
                    Out += '|typed=' + P.OrderNoFld.Value() + '/' + P.OtherFld.Value();
                end;
        end;
        if Step.EndsWith('update') then begin
            P.OrderNoFld.SetValue('U');
            Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        end;
        if Step.EndsWith('write') then begin
            Out += '|write=' + P.HW.Value();
            Out += '/' + P.HW.Value();
        end;
        Out += '|at=' + P.Tag.Value() + '/' + P.HV.Value() + ':' + Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardPlainHandler(var P: TestPage "WR4 Card Plain")
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        case true of
            Step.StartsWith('next'):
                P.Next();
            Step.StartsWith('prev'):
                P.Previous();
            Step = 'typed':
                begin
                    P.OrderNoFld.SetValue('X');
                    P.Next();
                    P.OtherFld.SetValue('Y');
                    P.Previous();
                    Out += '|typed=' + P.OrderNoFld.Value() + '/' + P.OtherFld.Value();
                end;
        end;
        if Step.EndsWith('update') then begin
            P.OrderNoFld.SetValue('U');
            Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        end;
        if Step.EndsWith('write') then begin
            Out += '|write=' + P.HW.Value();
            Out += '/' + P.HW.Value();
        end;
        Out += '|at=' + P.Tag.Value() + '/' + P.HV.Value() + ':' + Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure LPlusRepHandler(var P: TestPage "WR4 LPlus Rep")
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        case true of
            Step.StartsWith('next'):
                P.Next();
            Step.StartsWith('prev'):
                P.Previous();
            Step = 'typed':
                begin
                    P.OrderNoFld.SetValue('X');
                    P.Next();
                    P.OtherFld.SetValue('Y');
                    P.Previous();
                    Out += '|typed=' + P.OrderNoFld.Value() + '/' + P.OtherFld.Value();
                end;
        end;
        if Step.EndsWith('update') then begin
            P.OrderNoFld.SetValue('U');
            Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        end;
        if Step.EndsWith('write') then begin
            Out += '|write=' + P.HW.Value();
            Out += '/' + P.HW.Value();
        end;
        Out += '|at=' + P.Tag.Value() + '/' + P.HV.Value() + ':' + Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure LPlusPlainHandler(var P: TestPage "WR4 LPlus Plain")
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        case true of
            Step.StartsWith('next'):
                P.Next();
            Step.StartsWith('prev'):
                P.Previous();
            Step = 'typed':
                begin
                    P.OrderNoFld.SetValue('X');
                    P.Next();
                    P.OtherFld.SetValue('Y');
                    P.Previous();
                    Out += '|typed=' + P.OrderNoFld.Value() + '/' + P.OtherFld.Value();
                end;
        end;
        if Step.EndsWith('update') then begin
            P.OrderNoFld.SetValue('U');
            Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        end;
        if Step.EndsWith('write') then begin
            Out += '|write=' + P.HW.Value();
            Out += '/' + P.HW.Value();
        end;
        Out += '|at=' + P.Tag.Value() + '/' + P.HV.Value() + ':' + Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardNewHandler(var P: TestPage "WR4 Card New")
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        case true of
            Step.StartsWith('next'):
                P.Next();
            Step.StartsWith('prev'):
                P.Previous();
            Step = 'typed':
                begin
                    P.OrderNoFld.SetValue('X');
                    P.Next();
                    P.OtherFld.SetValue('Y');
                    P.Previous();
                    Out += '|typed=' + P.OrderNoFld.Value() + '/' + P.OtherFld.Value();
                end;
        end;
        if Step.EndsWith('update') then begin
            P.OrderNoFld.SetValue('U');
            Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        end;
        if Step.EndsWith('write') then begin
            Out += '|write=' + P.HW.Value();
            Out += '/' + P.HW.Value();
        end;
        Out += '|at=' + P.Tag.Value() + '/' + P.HV.Value() + ':' + Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure LPlusNewHandler(var P: TestPage "WR4 LPlus New")
    begin
        Out := 'open=' + P.Tag.Value() + ':' + Log.Take();
        case true of
            Step.StartsWith('next'):
                P.Next();
            Step.StartsWith('prev'):
                P.Previous();
            Step = 'typed':
                begin
                    P.OrderNoFld.SetValue('X');
                    P.Next();
                    P.OtherFld.SetValue('Y');
                    P.Previous();
                    Out += '|typed=' + P.OrderNoFld.Value() + '/' + P.OtherFld.Value();
                end;
        end;
        if Step.EndsWith('update') then begin
            P.OrderNoFld.SetValue('U');
            Out += '|val=' + P.Tag.Value() + ':' + Log.Take();
        end;
        if Step.EndsWith('write') then begin
            Out += '|write=' + P.HW.Value();
            Out += '/' + P.HW.Value();
        end;
        Out += '|at=' + P.Tag.Value() + '/' + P.HV.Value() + ':' + Log.Take();
        P.OK().Invoke();
    end;
}
