codeunit 75660 "LLM Neighbor Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LLM Log";

    local procedure Setup()
    var
        Setting: Record "LLM Setting";
        Resource: Record "LLM Resource";
    begin
        Log.Take();
        Setting.DeleteAll();
        Resource.DeleteAll();
        AddResource('R1', 'G1');
        AddResource('R2', 'G1');
        AddResource('R3', 'G2');
        Commit();
    end;

    local procedure AddResource(No: Code[20]; GroupCode: Code[20])
    var
        Resource: Record "LLM Resource";
    begin
        Resource."No." := No;
        Resource."Group Code" := GroupCode;
        Resource.Name := LowerCase(No);
        Resource.Insert();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
    // The probe's host, the row typed with a value that saves (LookupLeftMoveStops.al:613).

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SaveWorks()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;M R1 typed;T-mod R1 typed;validate R2', Log.Take());
    end;
    // OnModifyRecord answers false (:582).

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SaveDenied()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('DENY');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;M R1 DENY;validate R2', Log.Take());
    end;
    // No typed row: nothing to save.

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_NotTyped()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;
    // D1 the same value as stored.

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SameValue()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('r1');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;
    // D5 a key field typed.

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_KeyTyped()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host."No.".SetValue('R1K');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;
    // A Code field typed.

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_CodeFieldTyped()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.GroupCode.SetValue('G9');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;
    // Lookup twice.

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_LookupTwice()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('agcr R1;lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure NoModifyRecordHost_Typed()
    var
        Host: TestPage "LLM No ModifyRecord Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure NoPartHost_Typed()
    var
        Host: TestPage "LLM No Part Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2;agcr R1', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure AgrHost_Typed()
    var
        Host: TestPage "LLM AGR Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure B1_ArrayElementHost_Typed()
    var
        Host: TestPage "LLM B1 Array Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure B2_OwnTableArrayHost_Typed()
    var
        Host: TestPage "LLM B2 Own Array Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure B3_TempRecordHost_Typed()
    var
        Host: TestPage "LLM B3 Temp Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure B4_OwnTableGlobalHost_Typed()
    var
        Host: TestPage "LLM B4 Own Global Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure B5_PlainVarHost_Typed()
    var
        Host: TestPage "LLM B5 Plain Var Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure B6_RecFieldHost_Typed()
    var
        Host: TestPage "LLM B6 Rec Field Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure D2_PageVarChangesRecHost_Typed()
    var
        Host: TestPage "LLM D2 Page Var Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Host.Marker.SetValue('m');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure D4_LookupWritesRecHost_Typed()
    var
        Host: TestPage "LLM D4 Lookup Writes Rec Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ModifyAllowedFalseHost_Typed()
    var
        Host: TestPage "LLM ModifyAllowed Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ExtPageHost_Typed()
    var
        Host: TestPage "LLM Ext Page Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    // The save fails in the table's OnModify (:513 Lookup_SaveFails): served.
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SaveFails()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('FAILMOD');
        Log.Take();
        asserterror Host.ResourceNo.Lookup();
        Check('lookup;M R1 FAILMOD;T-mod R1 FAILMOD;validate R2;M R1 FAILMOD;T-mod R1 FAILMOD', Log.Take());
        Check('Validation error for Field: ,  Message = ''LLM table modify refused''', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure PickSecond(var ResourceList: TestPage "LLM Resource List")
    begin
        ResourceList.GoToKey('R2');
        ResourceList.OK().Invoke();
    end;
}
