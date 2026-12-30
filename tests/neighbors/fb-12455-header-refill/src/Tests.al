codeunit 54560 "N55 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N55 Log";

    [Test]
    procedure Agr_Replaced_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Replaced_Row1_Action()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Replaced_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Replaced_Row2_Action()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_NoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_NoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Kept_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Kept_Row1_Action()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Kept_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Kept_Row2_Action()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_KeptNoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_KeptNoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_NoRefill_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_NoRefill_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_SaveRecord_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_SaveRecord_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_MarkedOnly_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_MarkedOnly_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Partly_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_Partly_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_OverALoad_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_OverALoad_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_NoneLeft_Row1_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agr_NoneLeft_Row2_Set()
    var
        Ws: TestPage "N55 Agr";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Replaced_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Replaced_Row1_Action()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Replaced_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Replaced_Row2_Action()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_NoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_NoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Kept_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Kept_Row1_Action()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Kept_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Kept_Row2_Action()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_KeptNoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_KeptNoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_NoRefill_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_NoRefill_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_SaveRecord_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_SaveRecord_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_MarkedOnly_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_MarkedOnly_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Partly_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_Partly_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_OverALoad_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_OverALoad_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_NoneLeft_Row1_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Both_NoneLeft_Row2_Set()
    var
        Ws: TestPage "N55 Both";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Replaced_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Replaced_Row1_Action()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Replaced_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Replaced_Row2_Action()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_NoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_NoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Kept_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Kept_Row1_Action()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Kept_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Kept_Row2_Action()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_KeptNoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_KeptNoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_NoRefill_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_NoRefill_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_SaveRecord_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_SaveRecord_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_MarkedOnly_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_MarkedOnly_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Partly_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_Partly_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_OverALoad_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_OverALoad_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_NoneLeft_Row1_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Agcr_NoneLeft_Row2_Set()
    var
        Ws: TestPage "N55 Agcr";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Replaced_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Replaced_Row1_Action()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Replaced_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Replaced_Row2_Action()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_NoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_NoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('NoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Kept_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Kept_Row1_Action()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Kept_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Kept_Row2_Action()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Fill.Invoke();
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_KeptNoUpdate_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_KeptNoUpdate_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('KeptNoUpdate');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_NoRefill_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_NoRefill_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('NoRefill');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_SaveRecord_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_SaveRecord_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('SaveRecord');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_MarkedOnly_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_MarkedOnly_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('MarkedOnly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Partly_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_Partly_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('Partly');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_OverALoad_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_OverALoad_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('OverALoad');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_NoneLeft_Row1_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure List_NoneLeft_Row2_Set()
    var
        Ws: TestPage "N55 List";
        Got: Text;
    begin
        Log.Set('NoneLeft');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        Error(Got + Log.Take());
    end;

    [Test]
    procedure Locked_Replaced_Row1_Set()
    var
        Ws: TestPage "N55 Locked";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Error(Got);
    end;

    [Test]
    procedure Locked_Replaced_Row2_Set()
    var
        Ws: TestPage "N55 Locked";
        Got: Text;
    begin
        Log.Set('Replaced');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Error(Got);
    end;

    [Test]
    procedure Locked_Kept_Row1_Set()
    var
        Ws: TestPage "N55 Locked";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Error(Got);
    end;

    [Test]
    procedure Locked_Kept_Row2_Set()
    var
        Ws: TestPage "N55 Locked";
        Got: Text;
    begin
        Log.Set('Kept');
        Ws.OpenEdit();
        Ws.Next();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|' + Ws.RowKey.Value() + '|';
        Error(Got);
    end;
}
