codeunit 89412 "XS Tests H3"
{
    Subtype = Test;
    var
        L: Codeunit "XS Log";

    [Test]
    procedure H3_Stored_EBrec()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        Clear(R);
        R.Get('A');
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EBrec');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## RBE2 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE2 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## EBn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## EA ## EAn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## after {[Val: V] A/V/orig E1=outer E2=inner}');
    end;

    [Test]
    procedure H3_Stored_EBvar()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        Clear(R);
        R.Get('A');
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EBvar');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## RBE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## RAE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## EBn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## EAn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## RAE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## after {[Val: V] A/V/orig E1=outer}');
    end;

    [Test]
    procedure H3_Stored_EArec()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        Clear(R);
        R.Get('A');
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EArec');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## EBn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## RBE2 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE2 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## EAn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## after {[Val: V] A/V/orig E1=outer E2=inner}');
    end;

    [Test]
    procedure H3_Stored_EAvar()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        Clear(R);
        R.Get('A');
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EAvar');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## EBn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## RBE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## RAE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## EAn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## RAE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## after {[Val: V] A/V/orig E1=outer}');
    end;

    [Test]
    procedure H3_Stored_BaseTriggerControl()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        Clear(R);
        R.Get('A');
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', '');
        R.Validate(E3, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('E3 ## RBE2 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## RAE2 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## E3n x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## RAE3 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## after {[Val: V] A/V/orig E2=inner E3=outer}');
    end;

    [Test]
    procedure H3_Stored_ExtNoValidateInside()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        Clear(R);
        R.Get('A');
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'none');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## EBn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## EAn x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## RAE1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## after {[Val: V] A/V/orig E1=outer}');
    end;

    [Test]
    procedure H3_Tmp_EBrec()
    var
        R: Record "XS Row" temporary;
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EBrec');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## RBE2 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE2 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## EBn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## EA ## EAn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## after {[Val: V] A/V/orig E1=outer E2=inner}');
    end;

    [Test]
    procedure H3_Tmp_EBvar()
    var
        R: Record "XS Row" temporary;
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EBvar');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## RBE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## RAE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## EBn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## EAn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## RAE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## after {[Val: V] A/V/orig E1=outer}');
    end;

    [Test]
    procedure H3_Tmp_EArec()
    var
        R: Record "XS Row" temporary;
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EArec');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## EBn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## RBE2 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE2 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## EAn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## RAE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer E2=inner} ## after {[Val: V] A/V/orig E1=outer E2=inner}');
    end;

    [Test]
    procedure H3_Tmp_EAvar()
    var
        R: Record "XS Row" temporary;
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'EAvar');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## EBn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## RBE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## RAE2 x{[] A/V/orig E1=outer} r{[] A/V/orig E1=outer E2=inner} ## EAn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## RAE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## after {[Val: V] A/V/orig E1=outer}');
    end;

    [Test]
    procedure H3_Tmp_BaseTriggerControl()
    var
        R: Record "XS Row" temporary;
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', '');
        R.Validate(E3, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('E3 ## RBE2 x{[] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## RAE2 x{[] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## E3n x{[] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## RAE3 x{[] A/V/orig} r{[Val: V] A/V/orig E2=inner E3=outer} ## after {[Val: V] A/V/orig E2=inner E3=outer}');
    end;

    [Test]
    procedure H3_Tmp_ExtNoValidateInside()
    var
        R: Record "XS Row" temporary;
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.Init();
        R."Code" := 'A';
        R.Val := 'v';
        R.Name := 'orig';
        R.Insert();
        R.SetRange(Val, 'v');
        L.Set('X', 'NM', 'none');
        R.Validate(E1, 'outer');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EB ## EBn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## EA ## EAn x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## RAE1 x{[] A/V/orig} r{[Val: V] A/V/orig E1=outer} ## after {[Val: V] A/V/orig E1=outer}');
    end;
}
