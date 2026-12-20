codeunit 89410 "XS Tests H1"
{
    Subtype = Test;
    var
        L: Codeunit "XS Log";

    [Test]
    procedure H1_Stored_FAn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: V] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## A0 x{[Val: V] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: V] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Stored_FAn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Stored_FAn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAn=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAn=new} ## after {[Val: ZZ] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Stored_FAn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: V] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Stored_FAn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Stored_FAn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAn=new} ## after {[Val: ZZ] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Stored_FAt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: V] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[Val: V] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## A0 x{[Val: V] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: V] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Stored_FAt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Stored_FAt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAt=new} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAt=new} ## after {[Val: ZZ] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Stored_FAt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: V] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Stored_FAt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Stored_FAt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FAt=new} ## after {[Val: ZZ] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Stored_FBn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: V] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## A0 x{[Val: V] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: V] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Stored_FBn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Stored_FBn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBn=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBn=new} ## after {[Val: ZZ] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Stored_FBn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: V] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Stored_FBn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Stored_FBn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBn=new} ## after {[Val: ZZ] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Stored_FBt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: V] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[Val: V] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## A0 x{[Val: V] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: V] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Stored_FBt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Stored_FBt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBt=new} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBt=new} ## after {[Val: ZZ] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Stored_FBt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: V] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Stored_FBt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Stored_FBt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FBt=new} ## after {[Val: ZZ] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Stored_FCn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: V] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## Bx {[Val: V] A/V/orig FCn=new} ## A0 x{[Val: V] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: V] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## Ax {[Val: V] A/V/orig FCn=new} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Stored_FCn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## Bx {[Val: V] A/V/sx} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Stored_FCn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCn=new} ## Bx {[Val: ZZ] A/V/orig} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Stored_FCn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[Val: V] A/V/orig} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: V] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## Ax {[Val: V] A/V/orig FCn=new} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Stored_FCn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[Val: V] A/V/orig} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Stored_FCn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[Val: V] A/V/orig} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Stored_FCt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: V] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## Bx {[Val: V] A/V/orig FCt=new} ## T ## T x{[Val: V] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## A0 x{[Val: V] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: V] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## Ax {[Val: V] A/V/orig FCt=new} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Stored_FCt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## Bx {[Val: V] A/V/sx} ## T ## T x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Stored_FCt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCt=new} ## Bx {[Val: ZZ] A/V/orig} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Stored_FCt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[Val: V] A/V/orig} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: V] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## Ax {[Val: V] A/V/orig FCt=new} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Stored_FCt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[Val: V] A/V/orig} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Stored_FCt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[Val: V] A/V/orig} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FCt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Stored_FDn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: V] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## Bx {[Val: V] A/V/orig FDn=new} ## A0 x{[Val: V] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: V] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## Ax {[Val: V] A/V/orig FDn=new} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Stored_FDn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## Bx {[Val: V] A/V/sx} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Stored_FDn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDn=new} ## Bx {[Val: ZZ] A/V/orig} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Stored_FDn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[Val: V] A/V/orig} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: V] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## Ax {[Val: V] A/V/orig FDn=new} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Stored_FDn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[Val: V] A/V/orig} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Stored_FDn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[Val: V] A/V/orig} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Stored_FDt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: V] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## Bx {[Val: V] A/V/orig FDt=new} ## T ## T x{[Val: V] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## A0 x{[Val: V] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: V] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## Ax {[Val: V] A/V/orig FDt=new} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Stored_FDt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## Bx {[Val: V] A/V/sx} ## T ## T x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## A0 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Stored_FDt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDt=new} ## Bx {[Val: ZZ] A/V/orig} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Stored_FDt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[Val: V] A/V/orig} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: V] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## Ax {[Val: V] A/V/orig FDt=new} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Stored_FDt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[Val: V] A/V/orig} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: V] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## Ax {[Val: V] A/V/sx} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Stored_FDt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[Val: V] A/V/orig} ## T ## T x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[Val: V] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: ZZ] A/V/orig FDt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: ZZ] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Tmp_FAn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## A0 x{[] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## A1 x{[] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Tmp_FAn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Tmp_FAn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Tmp_FAn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[] A/V/orig FAn=new} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Tmp_FAn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Tmp_FAn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FAn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAn=new} ## after {[Val: V] A/V/orig FAn=new}');
    end;

    [Test]
    procedure H1_Tmp_FAt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## A0 x{[] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## A1 x{[] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Tmp_FAt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Tmp_FAt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Tmp_FAt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[] A/V/orig FAt=new} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Tmp_FAt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Tmp_FAt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FAt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FAt=new} ## after {[Val: V] A/V/orig FAt=new}');
    end;

    [Test]
    procedure H1_Tmp_FBn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## A0 x{[] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## A1 x{[] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Tmp_FBn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Tmp_FBn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Tmp_FBn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[] A/V/orig FBn=new} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Tmp_FBn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Tmp_FBn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FBn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBn=new} ## after {[Val: V] A/V/orig FBn=new}');
    end;

    [Test]
    procedure H1_Tmp_FBt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## A0 x{[] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## A1 x{[] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Tmp_FBt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Tmp_FBt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Tmp_FBt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[] A/V/orig FBt=new} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Tmp_FBt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Tmp_FBt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FBt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FBt=new} ## after {[Val: V] A/V/orig FBt=new}');
    end;

    [Test]
    procedure H1_Tmp_FCn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## Bx {[] A/V/orig FCn=new} ## A0 x{[] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## A1 x{[] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## Ax {[] A/V/orig FCn=new} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Tmp_FCn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## Bx {[] A/V/sx} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Tmp_FCn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[Val: ZZ] A/V/orig} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Tmp_FCn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[] A/V/orig} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[] A/V/orig FCn=new} r{[Val: V] A/V/orig FCn=new} ## Ax {[] A/V/orig FCn=new} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Tmp_FCn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[] A/V/orig} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FCn=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Tmp_FCn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FCn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Bx {[] A/V/orig} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FCn=new}');
    end;

    [Test]
    procedure H1_Tmp_FCt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## Bx {[] A/V/orig FCt=new} ## T ## T x{[] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## A0 x{[] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## A1 x{[] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## Ax {[] A/V/orig FCt=new} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Tmp_FCt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## Bx {[] A/V/sx} ## T ## T x{[] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Tmp_FCt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[Val: ZZ] A/V/orig} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Tmp_FCt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[] A/V/orig} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[] A/V/orig FCt=new} r{[Val: V] A/V/orig FCt=new} ## Ax {[] A/V/orig FCt=new} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Tmp_FCt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[] A/V/orig} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FCt=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Tmp_FCt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FCt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Bx {[] A/V/orig} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FCt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FCt=new}');
    end;

    [Test]
    procedure H1_Tmp_FDn_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## Bx {[] A/V/orig FDn=new} ## A0 x{[] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## A1 x{[] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## Ax {[] A/V/orig FDn=new} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Tmp_FDn_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## Bx {[] A/V/sx} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Tmp_FDn_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[Val: ZZ] A/V/orig} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Tmp_FDn_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[] A/V/orig} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[] A/V/orig FDn=new} r{[Val: V] A/V/orig FDn=new} ## Ax {[] A/V/orig FDn=new} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Tmp_FDn_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[] A/V/orig} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FDn=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Tmp_FDn_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FDn, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Bx {[] A/V/orig} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDn=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FDn=new}');
    end;

    [Test]
    procedure H1_Tmp_FDt_B_RC()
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
        L.Set('B', 'RC', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## Bx {[] A/V/orig FDt=new} ## T ## T x{[] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## A0 x{[] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## A1 x{[] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## Ax {[] A/V/orig FDt=new} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Tmp_FDt_B_NM()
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
        L.Set('B', 'NM', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## Bx {[] A/V/sx} ## T ## T x{[] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## A0 x{[] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Tmp_FDt_B_VW()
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
        L.Set('B', 'VW', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[Val: ZZ] A/V/orig} ## T ## T x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Tmp_FDt_A_RC()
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
        L.Set('A', 'RC', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[] A/V/orig} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[] A/V/orig FDt=new} r{[Val: V] A/V/orig FDt=new} ## Ax {[] A/V/orig FDt=new} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Tmp_FDt_A_NM()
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
        L.Set('A', 'NM', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[] A/V/orig} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[] A/V/sx} r{[Val: V] A/V/orig FDt=new} ## Ax {[] A/V/sx} ## after {[Val: V] A/V/orig FDt=new}');
    end;

    [Test]
    procedure H1_Tmp_FDt_A_VW()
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
        L.Set('A', 'VW', '');
        R.Validate(FDt, 'new');
        L.Put('after {' + R.Snap() + '}');
        L.Check('B0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## B1 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Bx {[] A/V/orig} ## T ## T x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A0 x{[] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## A1 x{[Val: ZZ] A/V/orig} r{[Val: V] A/V/orig FDt=new} ## Ax {[Val: ZZ] A/V/orig} ## after {[Val: V] A/V/orig FDt=new}');
    end;
}
