codeunit 89411 "XS Tests H2"
{
    Subtype = Test;
    var
        L: Codeunit "XS Log";

    [Test]
    procedure H2_Stored_NM()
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
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Stored_RC()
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
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Stored_VW()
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
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Tmp_NM()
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
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Tmp_RC()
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
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Tmp_VW()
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
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## after {[Val: V] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_TmpFresh_NM()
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
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_TmpFresh_RC()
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
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_TmpFresh_VW()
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
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## after {[Val: V] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Fresh_NM()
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
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Fresh_RC()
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
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Fresh_VW()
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
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Ins_NM()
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
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Ins_RC()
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
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Ins_VW()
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
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_FindFirst_NM()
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
        R.FindFirst();
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_FindFirst_RC()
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
        R.FindFirst();
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_FindFirst_VW()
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
        R.FindFirst();
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Mod_NM()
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
        R.Name := 'm';
        R.Modify();
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/m} r{[] A/V/m N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/m} r{[] A/V/m N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/m N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/m N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/m N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/m N1=n1v N2=n2v} ## after {[] A/V/m N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Mod_RC()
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
        R.Name := 'm';
        R.Modify();
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/m} r{[] A/V/m N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/m} r{[] A/V/m N1=n1v N2=n2v} ## N2b x{[] A/V/m N1=n1v N2=n2v} r{[] A/V/m N1=n1v N2=n2v} ## RAN2 x{[] A/V/m N1=n1v N2=n2v} r{[] A/V/m N1=n1v N2=n2v} ## N1n x{[] A/V/m N1=n1v N2=n2v} r{[] A/V/m N1=n1v N2=n2v} ## RAN1 x{[] A/V/m N1=n1v N2=n2v} r{[] A/V/m N1=n1v N2=n2v} ## after {[] A/V/m N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Mod_VW()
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
        R.Name := 'm';
        R.Modify();
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/m} r{[Val: V] A/V/m N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/m} r{[Val: V] A/V/m N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/m} r{[Val: ZZ] A/V/m N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/m} r{[Val: ZZ] A/V/m N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/m} r{[Val: ZZ] A/V/m N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/m} r{[Val: ZZ] A/V/m N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/m N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Assg_NM()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R0.Init();
        R0."Code" := 'A';
        R0.Val := 'v';
        R0.Name := 'orig';
        R0.Insert();
        R0.Get('A');
        R := R0;
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Assg_RC()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R0.Init();
        R0."Code" := 'A';
        R0.Val := 'v';
        R0.Name := 'orig';
        R0.Insert();
        R0.Get('A');
        R := R0;
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Assg_VW()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R0.Init();
        R0."Code" := 'A';
        R0.Val := 'v';
        R0.Name := 'orig';
        R0.Insert();
        R0.Get('A');
        R := R0;
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Copy_NM()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R0.Init();
        R0."Code" := 'A';
        R0.Val := 'v';
        R0.Name := 'orig';
        R0.Insert();
        R0.Get('A');
        R.Copy(R0);
        L.Set('X', 'NM', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/sx} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Copy_RC()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R0.Init();
        R0."Code" := 'A';
        R0.Val := 'v';
        R0.Name := 'orig';
        R0.Insert();
        R0.Get('A');
        R.Copy(R0);
        L.Set('X', 'RC', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[] A/V/orig} r{[] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[] A/V/orig} r{[] A/V/orig N1=n1v N2=n2v} ## N2b x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## N1n x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[] A/V/orig N1=n1v N2=n2v} r{[] A/V/orig N1=n1v N2=n2v} ## after {[] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2_Copy_VW()
    var
        R: Record "XS Row";
        R0: Record "XS Row";
        DF: DateFormula;
    begin
        Evaluate(DF, '<2D>');
        L.Take();
        R.DeleteAll();
        R0.Init();
        R0."Code" := 'A';
        R0.Val := 'v';
        R0.Name := 'orig';
        R0.Insert();
        R0.Get('A');
        R.Copy(R0);
        R.SetRange(Val, 'v');
        L.Set('X', 'VW', '');
        R.Validate(N1, 'n1v');
        L.Put('after {' + R.Snap() + '}');
        L.Check('RBN1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v} ## N1 ## N2 ## N2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig N1=n1v N2=n2v} ## N2b x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN2 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## N1n x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## RAN1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig N1=n1v N2=n2v} ## after {[Val: ZZ] A/V/orig N1=n1v N2=n2v}');
    end;

    [Test]
    procedure H2T_Stored_NB_Nest()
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
        R.Validate(NB1, 5);
        L.Put('after {' + R.Snap() + '}');
        L.Check('NB1 ## NB2 ## NB2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig NB1=5 NB2=7} ## NB2b x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## RANB2 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## NB1n x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## RANB1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## after {[Val: V] A/V/orig NB1=5 NB2=7}');
    end;

    [Test]
    procedure H2T_Stored_NT_Nest()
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
        R.Validate(NT1, 120000T);
        L.Put('after {' + R.Snap() + '}');
        L.Check('NT1 ## NT2 ## NT2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## NT2b x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## RANT2 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## NT1n x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## RANT1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## after {[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM}');
    end;

    [Test]
    procedure H2T_Stored_NF_Nest()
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
        R.Validate(NF1, DF);
        L.Put('after {' + R.Snap() + '}');
        L.Check('NF1 ## NF2 ## NF2a x{[Val: V] A/V/orig} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## NF2b x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## RANF2 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## NF1n x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## RANF1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## after {[Val: V] A/V/orig NF1=2D NF2=1D}');
    end;

    [Test]
    procedure H2T_Stored_TyB_Direct()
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
        R.Validate(TyB, 5);
        L.Put('after {' + R.Snap() + '}');
        L.Check('RATyB x{[Val: V] A/V/orig} r{[Val: V] A/V/orig TyB=5} ## after {[Val: V] A/V/orig TyB=5}');
    end;

    [Test]
    procedure H2T_Stored_TyT_Direct()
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
        R.Validate(TyT, 120000T);
        L.Put('after {' + R.Snap() + '}');
        L.Check('RATyT x{[Val: V] A/V/orig} r{[Val: V] A/V/orig TyT=12:00:00 PM} ## after {[Val: V] A/V/orig TyT=12:00:00 PM}');
    end;

    [Test]
    procedure H2T_Stored_TyF_Direct()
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
        R.Validate(TyF, DF);
        L.Put('after {' + R.Snap() + '}');
        L.Check('RATyF x{[Val: V] A/V/orig} r{[Val: V] A/V/orig TyF=2D} ## after {[Val: V] A/V/orig TyF=2D}');
    end;

    [Test]
    procedure H2T_Tmp_NB_Nest()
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
        R.Validate(NB1, 5);
        L.Put('after {' + R.Snap() + '}');
        L.Check('NB1 ## NB2 ## NB2a x{[] A/V/orig} r{[Val: V] A/V/orig NB1=5 NB2=7} ## NB2b x{[] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## RANB2 x{[] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## NB1n x{[] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## RANB1 x{[] A/V/sx} r{[Val: V] A/V/orig NB1=5 NB2=7} ## after {[Val: V] A/V/orig NB1=5 NB2=7}');
    end;

    [Test]
    procedure H2T_Tmp_NT_Nest()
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
        R.Validate(NT1, 120000T);
        L.Put('after {' + R.Snap() + '}');
        L.Check('NT1 ## NT2 ## NT2a x{[] A/V/orig} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## NT2b x{[] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## RANT2 x{[] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## NT1n x{[] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## RANT1 x{[] A/V/sx} r{[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM} ## after {[Val: V] A/V/orig NT1=12:00:00 PM NT2= 1:00:00 PM}');
    end;

    [Test]
    procedure H2T_Tmp_NF_Nest()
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
        R.Validate(NF1, DF);
        L.Put('after {' + R.Snap() + '}');
        L.Check('NF1 ## NF2 ## NF2a x{[] A/V/orig} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## NF2b x{[] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## RANF2 x{[] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## NF1n x{[] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## RANF1 x{[] A/V/sx} r{[Val: V] A/V/orig NF1=2D NF2=1D} ## after {[Val: V] A/V/orig NF1=2D NF2=1D}');
    end;

    [Test]
    procedure H2T_Tmp_TyB_Direct()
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
        R.Validate(TyB, 5);
        L.Put('after {' + R.Snap() + '}');
        L.Check('RATyB x{[] A/V/orig} r{[Val: V] A/V/orig TyB=5} ## after {[Val: V] A/V/orig TyB=5}');
    end;

    [Test]
    procedure H2T_Tmp_TyT_Direct()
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
        R.Validate(TyT, 120000T);
        L.Put('after {' + R.Snap() + '}');
        L.Check('RATyT x{[] A/V/orig} r{[Val: V] A/V/orig TyT=12:00:00 PM} ## after {[Val: V] A/V/orig TyT=12:00:00 PM}');
    end;

    [Test]
    procedure H2T_Tmp_TyF_Direct()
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
        R.Validate(TyF, DF);
        L.Put('after {' + R.Snap() + '}');
        L.Check('RATyF x{[] A/V/orig} r{[Val: V] A/V/orig TyF=2D} ## after {[Val: V] A/V/orig TyF=2D}');
    end;
}
