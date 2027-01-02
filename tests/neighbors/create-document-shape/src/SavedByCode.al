// A FactBox line edit that the part's own code saves, on the page a Create action opened, and an edit on a Document that
// Page.Run opened (corpus PR 3214, "RPM Create Part Typed Later"). Each test ends with an Error that carries the trace.
table 54780 "N12785 CDoc"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Ship; Code[10]) { }
        field(3; PartKey; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "N12785 CLog";
    begin
        Log.Add(StrSubstNo('t.mod[%1]', Ship));
    end;
}

table 54781 "N12785 CRow"
{
    fields
    {
        field(1; PartKey; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
        field(4; Extra; Text[30]) { }
    }
    keys { key(PK; PartKey, "Line No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "N12785 CLog";
    begin
        Log.Add(StrSubstNo('r.mod[%1,%2,%3]', "Line No.", Name, Extra));
    end;
}

codeunit 54780 "N12785 CLog"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Reset()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;

    procedure Row(Step: Text)
    var
        R: Record "N12785 CRow";
    begin
        R.Get('P1', 1);
        Add(StrSubstNo('%1{%2,%3}', Step, R.Name, R.Extra));
    end;

    procedure Doc(Step: Text)
    var
        D: Record "N12785 CDoc";
    begin
        if D.Get('D1') then
            Add(StrSubstNo('%1{%2}', Step, D.Ship))
        else
            Add(Step + '{none}');
    end;
}

page 54780 "N12785 CPart"
{
    PageType = ListPart;
    SourceTable = "N12785 CRow";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Name; Rec.Name) { }
                field(NameSave; Rec.Name) { trigger OnValidate() begin CurrPage.SaveRecord(); Log.Row('v'); end; }
                field(NameUpdT; Rec.Name) { trigger OnValidate() begin CurrPage.Update(true); Log.Row('v'); end; }
                field(NameUpdF; Rec.Name) { trigger OnValidate() begin CurrPage.Update(false); Log.Row('v'); end; }
                field(ExtraSave; Rec.Extra) { trigger OnValidate() begin CurrPage.SaveRecord(); Log.Row('v'); end; }
                field(NameLookup; Rec.Name) { trigger OnLookup(var Text: Text): Boolean begin CurrPage.SaveRecord(); Log.Row('lk'); end; }
                // Saved from a page extension's validate trigger; P_O* also have an own OnValidate.
                field(P_NAS; Rec.Extra) { }
                field(P_NBT; Rec.Extra) { }
                field(P_NBF; Rec.Extra) { }
                field(P_OAS; Rec.Extra) { trigger OnValidate() begin Log.Row('v'); end; }
            }
            field(PageVar; PageVar) { trigger OnValidate() begin Log.Row('v'); end; }
            field(PageVarSave; PageVar) { trigger OnValidate() begin CurrPage.SaveRecord(); Log.Row('v'); end; }
            field(PageVarExt; PageVar) { }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add(StrSubstNo('p.mod[%1,%2>%3]', Rec."Line No.", xRec.Name, Rec.Name));
    end;

    var
        Log: Codeunit "N12785 CLog";
        PageVar: Text[30];
}

page 54781 "N12785 CHost"
{
    PageType = Document;
    SourceTable = "N12785 CDoc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(ShipPartSave; Rec.Ship) { trigger OnValidate() begin CurrPage.Info.Page.SaveRecord(); Log.Row('v'); end; }
            field(ShipPartUpdT; Rec.Ship) { trigger OnValidate() begin CurrPage.Info.Page.Update(true); Log.Row('v'); end; }
            field(H_NAS; Rec.Ship) { }
            field(H_OBT; Rec.Ship) { trigger OnValidate() begin Log.Row('v'); end; }
        }
        area(FactBoxes) { part(Info; "N12785 CPart") { SubPageLink = PartKey = field(PartKey); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.PartKey := 'P1';
    end;

    var
        Log: Codeunit "N12785 CLog";
}

pageextension 54788 "N12785 CPart Ext" extends "N12785 CPart"
{
    layout
    {
        modify(P_NAS) { trigger OnAfterValidate() begin CurrPage.SaveRecord(); XLog.Row('x'); end; }
        modify(P_NBT) { trigger OnBeforeValidate() begin CurrPage.Update(true); XLog.Row('x'); end; }
        modify(P_NBF) { trigger OnBeforeValidate() begin CurrPage.Update(false); XLog.Row('x'); end; }
        modify(P_OAS) { trigger OnAfterValidate() begin CurrPage.SaveRecord(); XLog.Row('x'); end; }
        // A control that is not bound to a Rec field: no cell.
        modify(PageVarExt) { trigger OnAfterValidate() begin CurrPage.SaveRecord(); XLog.Row('x'); end; }
    }

    var
        XLog: Codeunit "N12785 CLog";
}

pageextension 54789 "N12785 CHost Ext" extends "N12785 CHost"
{
    layout
    {
        modify(H_NAS) { trigger OnAfterValidate() begin CurrPage.Info.Page.SaveRecord(); XLog.Row('x'); end; }
        modify(H_OBT) { trigger OnBeforeValidate() begin CurrPage.Info.Page.Update(true); XLog.Row('x'); end; }
    }

    var
        XLog: Codeunit "N12785 CLog";
}

page 54782 "N12785 CLauncher"
{
    PageType = Card;

    actions
    {
        area(Processing)
        {
            action(NewHost) { RunObject = page "N12785 CHost"; RunPageMode = Create; }
        }
    }
}

page 54783 "N12785 CPlain"
{
    PageType = Document;
    SourceTable = "N12785 CDoc";

    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Ship; Rec.Ship) { } }
        area(FactBoxes) { part(Info; "N12785 CPart") { SubPageLink = PartKey = field(PartKey); } }
    }
    actions { area(Processing) { action(HostAct) { trigger OnAction() begin Log.Doc('in'); end; } } }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "N12785 CLog";
}

page 54784 "N12785 CMod"
{
    PageType = Document;
    SourceTable = "N12785 CDoc";

    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Ship; Rec.Ship) { } }
        area(FactBoxes) { part(Info; "N12785 CPart") { SubPageLink = PartKey = field(PartKey); } }
    }
    actions { area(Processing) { action(HostAct) { trigger OnAction() begin Log.Doc('in'); end; } } }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add(StrSubstNo('h.mod[%1]', Rec.Ship));
        exit(true);
    end;

    var
        Log: Codeunit "N12785 CLog";
}

page 54785 "N12785 CModF"
{
    PageType = Document;
    SourceTable = "N12785 CDoc";

    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Ship; Rec.Ship) { } }
        area(FactBoxes) { part(Info; "N12785 CPart") { SubPageLink = PartKey = field(PartKey); } }
    }
    actions { area(Processing) { action(HostAct) { trigger OnAction() begin Log.Doc('in'); end; } } }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add(StrSubstNo('h.mod[%1]', Rec.Ship));
        exit(false);
    end;

    var
        Log: Codeunit "N12785 CLog";
}

page 54786 "N12785 CExtF"
{
    PageType = Document;
    SourceTable = "N12785 CDoc";

    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Ship; Rec.Ship) { } }
        area(FactBoxes) { part(Info; "N12785 CPart") { SubPageLink = PartKey = field(PartKey); } }
    }
    actions { area(Processing) { action(HostAct) { trigger OnAction() begin Log.Doc('in'); end; } } }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "N12785 CLog";
}

pageextension 54780 "N12785 CExtF Ext" extends "N12785 CExtF"
{
    trigger OnModifyRecord(): Boolean
    begin
        XLog.Add(StrSubstNo('x.mod[%1]', Rec.Ship));
        exit(false);
    end;

    var
        XLog: Codeunit "N12785 CLog";
}

page 54787 "N12785 CTPlain"
{
    PageType = Document;
    SourceTable = "N12785 CDoc";
    SourceTableTemporary = true;

    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Ship; Rec.Ship) { } }
        area(FactBoxes) { part(Info; "N12785 CPart") { SubPageLink = PartKey = field(PartKey); } }
    }
    actions { area(Processing) { action(HostAct) { trigger OnAction() begin Log.Doc('in'); end; } } }

    trigger OnOpenPage()
    begin
        Rec."No." := 'D1';
        Rec.PartKey := 'P1';
        if Rec.Insert() then;
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "N12785 CLog";
}

codeunit 54781 "N12785 Saved By Code"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N12785 CLog";
        L: TestPage "N12785 CLauncher";
        Rec: Record "N12785 CDoc";
        Temp: Record "N12785 CDoc" temporary;

    [Test] procedure C_Save_CL() var P: TestPage "N12785 CHost"; begin Create(P); P.Info.NameSave.SetValue('N1'); Cl(P); end;
    [Test] procedure C_UpdT_CL() var P: TestPage "N12785 CHost"; begin Create(P); P.Info.NameUpdT.SetValue('N1'); Cl(P); end;
    [Test] procedure C_UpdF_CL() var P: TestPage "N12785 CHost"; begin Create(P); P.Info.NameUpdF.SetValue('N1'); Cl(P); end;
    [Test] procedure C_N_ExtraSave() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.ExtraSave.SetValue('X1'); Cl(P); end;
    [Test] procedure C_N_Var() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.PageVar.SetValue('X1'); Cl(P); end;
    [Test] procedure C_N_VarSave() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.PageVarSave.SetValue('X1'); Cl(P); end;
    [Test] procedure C_N_HostPartSave() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.ShipPartSave.SetValue('S1'); Cl(P); end;
    [Test] procedure C_N_HostPartUpdT() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.ShipPartUpdT.SetValue('S1'); Cl(P); end;
    // No cell saves from a lookup: refused, as the write before it was.
    [Test] procedure Refused_C_N_LookupSave() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.NameLookup.Lookup(); Cl(P); end;

    [Test] procedure C_Ext_A_NAS() var P: TestPage "N12785 CHost"; begin Create(P); P.Info.P_NAS.SetValue('X1'); Cl(P); end;
    [Test] procedure C_Ext_B_NBT() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.P_NBT.SetValue('X1'); Cl(P); end;
    [Test] procedure C_Ext_B_OAS() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.P_OAS.SetValue('X1'); Cl(P); end;
    [Test] procedure C_Ext_B_NBF() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.P_NBF.SetValue('X1'); Cl(P); end;
    [Test] procedure C_Ext_H_NAS() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.H_NAS.SetValue('S1'); Cl(P); end;
    [Test] procedure C_Ext_H_OBT() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.H_OBT.SetValue('S1'); Cl(P); end;
    [Test] procedure C_Ext_Var() var P: TestPage "N12785 CHost"; begin Create(P); Pend(P); P.Info.PageVarExt.SetValue('X1'); Cl(P); end;

    [Test] procedure T_Plain() var P: TestPage "N12785 CPlain"; begin Start(false); P.Trap(); Page.Run(Page::"N12785 CPlain", Temp); P.Ship.SetValue('S1'); Log.Doc('sv'); P.HostAct.Invoke(); P.Close(); Done(); end;
    [Test] procedure T_TPlain() var P: TestPage "N12785 CTPlain"; begin Start(false); P.Trap(); Page.Run(Page::"N12785 CTPlain", Temp); P.Ship.SetValue('S1'); Log.Doc('sv'); P.HostAct.Invoke(); P.Close(); Done(); end;
    [Test] procedure R_Mod() var P: TestPage "N12785 CMod"; begin Start(true); P.Trap(); Page.Run(Page::"N12785 CMod", Rec); P.Ship.SetValue('S1'); Log.Doc('sv'); P.HostAct.Invoke(); P.Close(); Done(); end;
    [Test] procedure R_ModF() var P: TestPage "N12785 CModF"; begin Start(true); P.Trap(); Page.Run(Page::"N12785 CModF", Rec); P.Ship.SetValue('S1'); Log.Doc('sv'); P.HostAct.Invoke(); P.Close(); Done(); end;
    [Test] procedure T_ModF() var P: TestPage "N12785 CModF"; begin Start(false); P.Trap(); Page.Run(Page::"N12785 CModF", Temp); P.Ship.SetValue('S1'); Log.Doc('sv'); P.HostAct.Invoke(); P.Close(); Done(); end;
    [Test] procedure R_ExtF() var P: TestPage "N12785 CExtF"; begin Start(true); P.Trap(); Page.Run(Page::"N12785 CExtF", Rec); P.Ship.SetValue('S1'); Log.Doc('sv'); P.HostAct.Invoke(); P.Close(); Done(); end;

    [TryFunction]
    local procedure CloseLauncher()
    begin
        L.Close();
    end;

    local procedure Create(var P: TestPage "N12785 CHost")
    begin
        Start(false);
        L.OpenEdit();
        P.Trap();
        L.NewHost.Invoke();
    end;

    local procedure Pend(var P: TestPage "N12785 CHost")
    begin
        P.Info.Name.SetValue('N1');
        Log.Row('p');
    end;

    local procedure Cl(var P: TestPage "N12785 CHost")
    begin
        Log.Row('t');
        P.Close();
        Log.Row('end');
        Error('actual <%1>', Log.Get());
    end;

    local procedure Done()
    begin
        Log.Doc('end');
        if Temp.Get('D1') then
            Log.Add(StrSubstNo('caller{%1}', Temp.Ship));
        Error('actual <%1>', Log.Get());
    end;

    local procedure Start(DbRow: Boolean)
    var
        D: Record "N12785 CDoc";
        R: Record "N12785 CRow";
    begin
        if CloseLauncher() then;
        D.DeleteAll();
        R.DeleteAll();
        R.PartKey := 'P1';
        R.Name := 'N0';
        R."Line No." := 1;
        R.Insert();
        Temp.DeleteAll();
        Temp."No." := 'D1';
        Temp.PartKey := 'P1';
        Rec := Temp;
        if DbRow then
            Rec.Insert()
        else
            Temp.Insert();
        Log.Reset();
    end;
}
