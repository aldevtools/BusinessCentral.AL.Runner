// The write of a nested OnValidate or table procedure in the shared xRec, read by the trigger around it and by the later
// triggers. Expected values are what BC 28.5 answers (standalone app, probe cells "XP").
// Left out: the Copy cells and the Clear-in-Modify cells, which change Rec's view on BC only (xrec-rec-one-view), and BM_V_SetRange_F,
// OM_V_Clear_L, OM_V_FindLast_L, OM_V_SetRange_F, which turn from a flagged to a clean pass, a state differences.tsv cannot name without a pin.
table 50120 "XN Sh Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[20]) { }
        field(4; Mirror; Integer)
        {
            trigger OnValidate()
            var
        Mode: Codeunit "XN Sh Mode";
        Reader: Codeunit "XN Sh Reader";
        Other: Record "XN Sh Row";
    begin
        case Mode.What() of
            'Read': ;
            'Write': xRec.Serial := 7;
            'FindSet': if xRec.FindSet() then;
            'FindLast': if xRec.FindLast() then;
            'Next': if xRec.Next() = 0 then;
            'Get': if xRec.Get(9) then;
            'Clear': Clear(xRec);
            'Reset': xRec.Reset();
            'SetRange': xRec.SetRange(Serial, 1, 99);
            'SetKey': xRec.SetCurrentKey(Id);
            'Init': xRec.Init();
            'Assign': begin Other.Id := 5; Other.Serial := 55; Other.Name := 'O'; xRec := Other; end;
            'Copy': begin Other.Id := 5; Other.Serial := 55; Other.SetRange(Serial, 50, 60); xRec.Copy(Other); end;
            'ByVar': Reader.Change(xRec);
        end;
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } key(ByName; Name) { } }

    procedure Act()
    var
        Mode: Codeunit "XN Sh Mode";
        Reader: Codeunit "XN Sh Reader";
        Other: Record "XN Sh Row";
    begin
        case Mode.What() of
            'Read': ;
            'Write': xRec.Serial := 7;
            'FindSet': if xRec.FindSet() then;
            'FindLast': if xRec.FindLast() then;
            'Next': if xRec.Next() = 0 then;
            'Get': if xRec.Get(9) then;
            'Clear': Clear(xRec);
            'Reset': xRec.Reset();
            'SetRange': xRec.SetRange(Serial, 1, 99);
            'SetKey': xRec.SetCurrentKey(Id);
            'Init': xRec.Init();
            'Assign': begin Other.Id := 5; Other.Serial := 55; Other.Name := 'O'; xRec := Other; end;
            'Copy': begin Other.Id := 5; Other.Serial := 55; Other.SetRange(Serial, 50, 60); xRec.Copy(Other); end;
            'ByVar': Reader.Change(xRec);
        end;
    end;

    trigger OnInsert()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('OI') then Mode.Add('OI:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('OI') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
    trigger OnModify()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('OM') then Mode.Add('OM:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('OM') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
    trigger OnDelete()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('OD') then Mode.Add('OD:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('OD') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
}
tableextension 50120 "XN Sh Row Ext" extends "XN Sh Row"
{
    fields
    {
        field(50121; "Ext Mirror"; Integer)
        {
            trigger OnValidate()
            var
        Mode: Codeunit "XN Sh Mode";
        Reader: Codeunit "XN Sh Reader";
        Other: Record "XN Sh Row";
    begin
        case Mode.What() of
            'Read': ;
            'Write': xRec.Serial := 7;
            'FindSet': if xRec.FindSet() then;
            'FindLast': if xRec.FindLast() then;
            'Next': if xRec.Next() = 0 then;
            'Get': if xRec.Get(9) then;
            'Clear': Clear(xRec);
            'Reset': xRec.Reset();
            'SetRange': xRec.SetRange(Serial, 1, 99);
            'SetKey': xRec.SetCurrentKey(Id);
            'Init': xRec.Init();
            'Assign': begin Other.Id := 5; Other.Serial := 55; Other.Name := 'O'; xRec := Other; end;
            'Copy': begin Other.Id := 5; Other.Serial := 55; Other.SetRange(Serial, 50, 60); xRec.Copy(Other); end;
            'ByVar': Reader.Change(xRec);
        end;
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('BI') then Mode.Add('BI:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('BI') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
            'X': Rec.Validate("Ext Mirror", 1);
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
    trigger OnAfterInsert()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('AI') then Mode.Add('AI:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('AI') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
            'X': Rec.Validate("Ext Mirror", 1);
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
    trigger OnBeforeModify()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('BM') then Mode.Add('BM:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('BM') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
            'X': Rec.Validate("Ext Mirror", 1);
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('BD') then Mode.Add('BD:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('BD') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
            'X': Rec.Validate("Ext Mirror", 1);
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
    trigger OnAfterDelete()
    var
        Mode: Codeunit "XN Sh Mode";
    begin
        if Mode.Later('AD') then Mode.Add('AD:' + Format(xRec.Serial) + '/' + xRec.Name);
        if not Mode.At('AD') then exit;
        if Mode.Level() = 'F' then Mode.Add('b:' + Format(xRec.Serial) + '/' + xRec.Name);
        if Mode.Level() = 'V' then Mode.Add('b:' + xRec.GetFilters() + '/' + xRec.CurrentKey());
        case Mode.Via() of
            'V': Rec.Validate(Mirror, 1);
            'P': Rec.Act();
            'X': Rec.Validate("Ext Mirror", 1);
        end;
        if Mode.Level() = 'F' then Mode.Add('a:' + Format(xRec.Serial) + '/' + xRec.Name + ' R:' + Format(Rec.Serial) + '/' + Rec.Name);
        if Mode.Level() = 'V' then Mode.Add('a:' + xRec.GetFilters() + '/' + xRec.CurrentKey() + ' R:' + Rec.GetFilters() + '/' + Rec.CurrentKey());
    end;
}
codeunit 50120 "XN Sh Mode"
{
    SingleInstance = true;
    var W, A, V, L, S : Text;
    Passed: Boolean;
    procedure Start(NewW: Text; NewV: Text; NewA: Text; NewL: Text) begin W := NewW; V := NewV; A := NewA; L := NewL; S := ''; Passed := false; end;
    procedure At(Here: Text): Boolean begin if W = Here then Passed := true; exit(W = Here); end;
    procedure Later(Here: Text): Boolean begin exit((L = 'L') and Passed and (Here <> W)); end;
    procedure What(): Text begin exit(A); end;
    procedure Via(): Text begin exit(V); end;
    procedure Level(): Text begin exit(L); end;
    procedure Add(T: Text) begin S += T + ';'; end;
    procedure Result(): Text begin exit(S); end;
}
codeunit 50121 "XN Sh Reader"
{
    procedure Change(var R: Record "XN Sh Row") begin R.Serial := 77; end;
}
codeunit 50122 "XN Sh Lib"
{
    procedure Go(Where: Text; Via: Text; What: Text; Level: Text; Expected: Text)
    var
        Row: Record "XN Sh Row";
        Mode: Codeunit "XN Sh Mode";
    begin
        Mode.Start('', '', '', '');
        Row.DeleteAll();
        Row.Id := 8; Row.Serial := 41; Row.Name := 'A'; Row.Insert();
        Row.Id := 9; Row.Serial := 45; Row.Name := 'OLD'; Row.Insert();
        Clear(Row);
        Row.Id := 1; Row.Serial := 42; Row.Name := 'M';
        if CopyStr(Where, 2, 1) <> 'I' then Row.Insert();
        Row.SetRange(Serial, 40, 50);
        Row.SetCurrentKey(Name);
        Row.Serial := 43;
        Mode.Start(Where, Via, What, Level);
        case CopyStr(Where, 2, 1) of
            'I': Row.Insert(true);
            'M': Row.Modify(true);
            'D': Row.Delete(true);
        end;
        Mode.Add('S:' + Format(Row.Serial));
        asserterror Error('GOT ' + Mode.Result());
        if GetLastErrorText() <> Expected then Error('%1', GetLastErrorText());
    end;
}
codeunit 50123 "XN Sh BI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure BI_V_Write_F() begin Lib.Go('BI', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BI_V_Write_V() begin Lib.Go('BI', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_V_Write_L() begin Lib.Go('BI', 'V', 'Write', 'L', 'GOT OI:7/M;AI:7/M;S:43;'); end;
    [Test] procedure BI_V_FindLast_F() begin Lib.Go('BI', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BI_V_FindLast_V() begin Lib.Go('BI', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_V_FindLast_L() begin Lib.Go('BI', 'V', 'FindLast', 'L', 'GOT OI:45/OLD;AI:45/OLD;S:43;'); end;
    [Test] procedure BI_V_Clear_F() begin Lib.Go('BI', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BI_V_Clear_V() begin Lib.Go('BI', 'V', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure BI_V_Clear_L() begin Lib.Go('BI', 'V', 'Clear', 'L', 'GOT OI:0/;AI:0/;S:43;'); end;
    [Test] procedure BI_V_SetRange_F() begin Lib.Go('BI', 'V', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BI_V_SetRange_V() begin Lib.Go('BI', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BI_V_Assign_F() begin Lib.Go('BI', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BI_V_Assign_V() begin Lib.Go('BI', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_V_Assign_L() begin Lib.Go('BI', 'V', 'Assign', 'L', 'GOT OI:55/O;AI:55/O;S:43;'); end;
    [Test] procedure BI_V_ByVar_F() begin Lib.Go('BI', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BI_V_ByVar_V() begin Lib.Go('BI', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_P_Write_F() begin Lib.Go('BI', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BI_P_Write_V() begin Lib.Go('BI', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_P_Write_L() begin Lib.Go('BI', 'P', 'Write', 'L', 'GOT OI:7/M;AI:7/M;S:43;'); end;
    [Test] procedure BI_P_FindLast_F() begin Lib.Go('BI', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BI_P_FindLast_V() begin Lib.Go('BI', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_P_FindLast_L() begin Lib.Go('BI', 'P', 'FindLast', 'L', 'GOT OI:45/OLD;AI:45/OLD;S:43;'); end;
    [Test] procedure BI_P_Clear_F() begin Lib.Go('BI', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BI_P_Clear_V() begin Lib.Go('BI', 'P', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure BI_P_Clear_L() begin Lib.Go('BI', 'P', 'Clear', 'L', 'GOT OI:0/;AI:0/;S:43;'); end;
    [Test] procedure BI_P_SetRange_F() begin Lib.Go('BI', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BI_P_SetRange_V() begin Lib.Go('BI', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BI_P_Assign_F() begin Lib.Go('BI', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BI_P_Assign_V() begin Lib.Go('BI', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_P_Assign_L() begin Lib.Go('BI', 'P', 'Assign', 'L', 'GOT OI:55/O;AI:55/O;S:43;'); end;
    [Test] procedure BI_P_ByVar_F() begin Lib.Go('BI', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BI_P_ByVar_V() begin Lib.Go('BI', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_X_Write_F() begin Lib.Go('BI', 'X', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BI_X_Write_V() begin Lib.Go('BI', 'X', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_X_Write_L() begin Lib.Go('BI', 'X', 'Write', 'L', 'GOT OI:7/M;AI:7/M;S:43;'); end;
    [Test] procedure BI_X_FindLast_F() begin Lib.Go('BI', 'X', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BI_X_FindLast_V() begin Lib.Go('BI', 'X', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_X_FindLast_L() begin Lib.Go('BI', 'X', 'FindLast', 'L', 'GOT OI:45/OLD;AI:45/OLD;S:43;'); end;
    [Test] procedure BI_X_Clear_F() begin Lib.Go('BI', 'X', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BI_X_Clear_V() begin Lib.Go('BI', 'X', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure BI_X_Clear_L() begin Lib.Go('BI', 'X', 'Clear', 'L', 'GOT OI:0/;AI:0/;S:43;'); end;
    [Test] procedure BI_X_SetRange_F() begin Lib.Go('BI', 'X', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BI_X_SetRange_V() begin Lib.Go('BI', 'X', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BI_X_Assign_F() begin Lib.Go('BI', 'X', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BI_X_Assign_V() begin Lib.Go('BI', 'X', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BI_X_Assign_L() begin Lib.Go('BI', 'X', 'Assign', 'L', 'GOT OI:55/O;AI:55/O;S:43;'); end;
    [Test] procedure BI_X_ByVar_F() begin Lib.Go('BI', 'X', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BI_X_ByVar_V() begin Lib.Go('BI', 'X', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
codeunit 50124 "XN Sh AI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure AI_V_Write_F() begin Lib.Go('AI', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure AI_V_Write_V() begin Lib.Go('AI', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_V_Write_L() begin Lib.Go('AI', 'V', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_V_FindLast_F() begin Lib.Go('AI', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure AI_V_FindLast_V() begin Lib.Go('AI', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_V_FindLast_L() begin Lib.Go('AI', 'V', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_V_Clear_F() begin Lib.Go('AI', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure AI_V_Clear_V() begin Lib.Go('AI', 'V', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure AI_V_Clear_L() begin Lib.Go('AI', 'V', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_V_SetRange_F() begin Lib.Go('AI', 'V', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure AI_V_SetRange_V() begin Lib.Go('AI', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure AI_V_Assign_F() begin Lib.Go('AI', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure AI_V_Assign_V() begin Lib.Go('AI', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_V_Assign_L() begin Lib.Go('AI', 'V', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_V_ByVar_F() begin Lib.Go('AI', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure AI_V_ByVar_V() begin Lib.Go('AI', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_P_Write_F() begin Lib.Go('AI', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure AI_P_Write_V() begin Lib.Go('AI', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_P_Write_L() begin Lib.Go('AI', 'P', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_P_FindLast_F() begin Lib.Go('AI', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure AI_P_FindLast_V() begin Lib.Go('AI', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_P_FindLast_L() begin Lib.Go('AI', 'P', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_P_Clear_F() begin Lib.Go('AI', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure AI_P_Clear_V() begin Lib.Go('AI', 'P', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure AI_P_Clear_L() begin Lib.Go('AI', 'P', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_P_SetRange_F() begin Lib.Go('AI', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure AI_P_SetRange_V() begin Lib.Go('AI', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure AI_P_Assign_F() begin Lib.Go('AI', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure AI_P_Assign_V() begin Lib.Go('AI', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_P_Assign_L() begin Lib.Go('AI', 'P', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_P_ByVar_F() begin Lib.Go('AI', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure AI_P_ByVar_V() begin Lib.Go('AI', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_X_Write_F() begin Lib.Go('AI', 'X', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure AI_X_Write_V() begin Lib.Go('AI', 'X', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_X_Write_L() begin Lib.Go('AI', 'X', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_X_FindLast_F() begin Lib.Go('AI', 'X', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure AI_X_FindLast_V() begin Lib.Go('AI', 'X', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_X_FindLast_L() begin Lib.Go('AI', 'X', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_X_Clear_F() begin Lib.Go('AI', 'X', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure AI_X_Clear_V() begin Lib.Go('AI', 'X', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure AI_X_Clear_L() begin Lib.Go('AI', 'X', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_X_SetRange_F() begin Lib.Go('AI', 'X', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure AI_X_SetRange_V() begin Lib.Go('AI', 'X', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure AI_X_Assign_F() begin Lib.Go('AI', 'X', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure AI_X_Assign_V() begin Lib.Go('AI', 'X', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AI_X_Assign_L() begin Lib.Go('AI', 'X', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure AI_X_ByVar_F() begin Lib.Go('AI', 'X', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure AI_X_ByVar_V() begin Lib.Go('AI', 'X', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
codeunit 50125 "XN Sh BD Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure BD_V_Write_F() begin Lib.Go('BD', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BD_V_Write_V() begin Lib.Go('BD', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_V_Write_L() begin Lib.Go('BD', 'V', 'Write', 'L', 'GOT OD:7/M;AD:7/M;S:43;'); end;
    [Test] procedure BD_V_FindLast_F() begin Lib.Go('BD', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BD_V_FindLast_V() begin Lib.Go('BD', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_V_FindLast_L() begin Lib.Go('BD', 'V', 'FindLast', 'L', 'GOT OD:45/OLD;AD:45/OLD;S:43;'); end;
    [Test] procedure BD_V_Clear_F() begin Lib.Go('BD', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BD_V_Clear_V() begin Lib.Go('BD', 'V', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure BD_V_Clear_L() begin Lib.Go('BD', 'V', 'Clear', 'L', 'GOT OD:0/;AD:0/;S:43;'); end;
    [Test] procedure BD_V_SetRange_F() begin Lib.Go('BD', 'V', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BD_V_SetRange_V() begin Lib.Go('BD', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BD_V_Assign_F() begin Lib.Go('BD', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BD_V_Assign_V() begin Lib.Go('BD', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_V_Assign_L() begin Lib.Go('BD', 'V', 'Assign', 'L', 'GOT OD:55/O;AD:55/O;S:43;'); end;
    [Test] procedure BD_V_ByVar_F() begin Lib.Go('BD', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BD_V_ByVar_V() begin Lib.Go('BD', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_P_Write_F() begin Lib.Go('BD', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BD_P_Write_V() begin Lib.Go('BD', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_P_Write_L() begin Lib.Go('BD', 'P', 'Write', 'L', 'GOT OD:7/M;AD:7/M;S:43;'); end;
    [Test] procedure BD_P_FindLast_F() begin Lib.Go('BD', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BD_P_FindLast_V() begin Lib.Go('BD', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_P_FindLast_L() begin Lib.Go('BD', 'P', 'FindLast', 'L', 'GOT OD:45/OLD;AD:45/OLD;S:43;'); end;
    [Test] procedure BD_P_Clear_F() begin Lib.Go('BD', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BD_P_Clear_V() begin Lib.Go('BD', 'P', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure BD_P_Clear_L() begin Lib.Go('BD', 'P', 'Clear', 'L', 'GOT OD:0/;AD:0/;S:43;'); end;
    [Test] procedure BD_P_SetRange_F() begin Lib.Go('BD', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BD_P_SetRange_V() begin Lib.Go('BD', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BD_P_Assign_F() begin Lib.Go('BD', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BD_P_Assign_V() begin Lib.Go('BD', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_P_Assign_L() begin Lib.Go('BD', 'P', 'Assign', 'L', 'GOT OD:55/O;AD:55/O;S:43;'); end;
    [Test] procedure BD_P_ByVar_F() begin Lib.Go('BD', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BD_P_ByVar_V() begin Lib.Go('BD', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_X_Write_F() begin Lib.Go('BD', 'X', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BD_X_Write_V() begin Lib.Go('BD', 'X', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_X_Write_L() begin Lib.Go('BD', 'X', 'Write', 'L', 'GOT OD:7/M;AD:7/M;S:43;'); end;
    [Test] procedure BD_X_FindLast_F() begin Lib.Go('BD', 'X', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BD_X_FindLast_V() begin Lib.Go('BD', 'X', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_X_FindLast_L() begin Lib.Go('BD', 'X', 'FindLast', 'L', 'GOT OD:45/OLD;AD:45/OLD;S:43;'); end;
    [Test] procedure BD_X_Clear_F() begin Lib.Go('BD', 'X', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BD_X_Clear_V() begin Lib.Go('BD', 'X', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure BD_X_Clear_L() begin Lib.Go('BD', 'X', 'Clear', 'L', 'GOT OD:0/;AD:0/;S:43;'); end;
    [Test] procedure BD_X_SetRange_F() begin Lib.Go('BD', 'X', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BD_X_SetRange_V() begin Lib.Go('BD', 'X', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BD_X_Assign_F() begin Lib.Go('BD', 'X', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BD_X_Assign_V() begin Lib.Go('BD', 'X', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BD_X_Assign_L() begin Lib.Go('BD', 'X', 'Assign', 'L', 'GOT OD:55/O;AD:55/O;S:43;'); end;
    [Test] procedure BD_X_ByVar_F() begin Lib.Go('BD', 'X', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BD_X_ByVar_V() begin Lib.Go('BD', 'X', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
codeunit 50126 "XN Sh AD Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure AD_V_Write_F() begin Lib.Go('AD', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure AD_V_Write_V() begin Lib.Go('AD', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_V_Write_L() begin Lib.Go('AD', 'V', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_V_FindLast_F() begin Lib.Go('AD', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure AD_V_FindLast_V() begin Lib.Go('AD', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_V_FindLast_L() begin Lib.Go('AD', 'V', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_V_Clear_F() begin Lib.Go('AD', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure AD_V_Clear_V() begin Lib.Go('AD', 'V', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure AD_V_Clear_L() begin Lib.Go('AD', 'V', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_V_SetRange_F() begin Lib.Go('AD', 'V', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure AD_V_SetRange_V() begin Lib.Go('AD', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure AD_V_Assign_F() begin Lib.Go('AD', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure AD_V_Assign_V() begin Lib.Go('AD', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_V_Assign_L() begin Lib.Go('AD', 'V', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_V_ByVar_F() begin Lib.Go('AD', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure AD_V_ByVar_V() begin Lib.Go('AD', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_P_Write_F() begin Lib.Go('AD', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure AD_P_Write_V() begin Lib.Go('AD', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_P_Write_L() begin Lib.Go('AD', 'P', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_P_FindLast_F() begin Lib.Go('AD', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure AD_P_FindLast_V() begin Lib.Go('AD', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_P_FindLast_L() begin Lib.Go('AD', 'P', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_P_Clear_F() begin Lib.Go('AD', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure AD_P_Clear_V() begin Lib.Go('AD', 'P', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure AD_P_Clear_L() begin Lib.Go('AD', 'P', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_P_SetRange_F() begin Lib.Go('AD', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure AD_P_SetRange_V() begin Lib.Go('AD', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure AD_P_Assign_F() begin Lib.Go('AD', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure AD_P_Assign_V() begin Lib.Go('AD', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_P_Assign_L() begin Lib.Go('AD', 'P', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_P_ByVar_F() begin Lib.Go('AD', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure AD_P_ByVar_V() begin Lib.Go('AD', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_X_Write_F() begin Lib.Go('AD', 'X', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure AD_X_Write_V() begin Lib.Go('AD', 'X', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_X_Write_L() begin Lib.Go('AD', 'X', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_X_FindLast_F() begin Lib.Go('AD', 'X', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure AD_X_FindLast_V() begin Lib.Go('AD', 'X', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_X_FindLast_L() begin Lib.Go('AD', 'X', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_X_Clear_F() begin Lib.Go('AD', 'X', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure AD_X_Clear_V() begin Lib.Go('AD', 'X', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure AD_X_Clear_L() begin Lib.Go('AD', 'X', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_X_SetRange_F() begin Lib.Go('AD', 'X', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure AD_X_SetRange_V() begin Lib.Go('AD', 'X', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure AD_X_Assign_F() begin Lib.Go('AD', 'X', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure AD_X_Assign_V() begin Lib.Go('AD', 'X', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure AD_X_Assign_L() begin Lib.Go('AD', 'X', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure AD_X_ByVar_F() begin Lib.Go('AD', 'X', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure AD_X_ByVar_V() begin Lib.Go('AD', 'X', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
codeunit 50127 "XN Sh On Ins Del Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure OI_V_Write_F() begin Lib.Go('OI', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure OI_V_Write_V() begin Lib.Go('OI', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_V_Write_L() begin Lib.Go('OI', 'V', 'Write', 'L', 'GOT AI:7/M;S:43;'); end;
    [Test] procedure OI_V_FindLast_F() begin Lib.Go('OI', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure OI_V_FindLast_V() begin Lib.Go('OI', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_V_FindLast_L() begin Lib.Go('OI', 'V', 'FindLast', 'L', 'GOT AI:45/OLD;S:43;'); end;
    [Test] procedure OI_V_Clear_F() begin Lib.Go('OI', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure OI_V_Clear_V() begin Lib.Go('OI', 'V', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure OI_V_Clear_L() begin Lib.Go('OI', 'V', 'Clear', 'L', 'GOT AI:0/;S:43;'); end;
    [Test] procedure OI_V_SetRange_F() begin Lib.Go('OI', 'V', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure OI_V_SetRange_V() begin Lib.Go('OI', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure OI_V_Assign_F() begin Lib.Go('OI', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure OI_V_Assign_V() begin Lib.Go('OI', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_V_Assign_L() begin Lib.Go('OI', 'V', 'Assign', 'L', 'GOT AI:55/O;S:43;'); end;
    [Test] procedure OI_V_ByVar_F() begin Lib.Go('OI', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure OI_V_ByVar_V() begin Lib.Go('OI', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_P_Write_F() begin Lib.Go('OI', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure OI_P_Write_V() begin Lib.Go('OI', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_P_Write_L() begin Lib.Go('OI', 'P', 'Write', 'L', 'GOT AI:7/M;S:43;'); end;
    [Test] procedure OI_P_FindLast_F() begin Lib.Go('OI', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure OI_P_FindLast_V() begin Lib.Go('OI', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_P_FindLast_L() begin Lib.Go('OI', 'P', 'FindLast', 'L', 'GOT AI:45/OLD;S:43;'); end;
    [Test] procedure OI_P_Clear_F() begin Lib.Go('OI', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure OI_P_Clear_V() begin Lib.Go('OI', 'P', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure OI_P_Clear_L() begin Lib.Go('OI', 'P', 'Clear', 'L', 'GOT AI:0/;S:43;'); end;
    [Test] procedure OI_P_SetRange_F() begin Lib.Go('OI', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure OI_P_SetRange_V() begin Lib.Go('OI', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure OI_P_Assign_F() begin Lib.Go('OI', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure OI_P_Assign_V() begin Lib.Go('OI', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OI_P_Assign_L() begin Lib.Go('OI', 'P', 'Assign', 'L', 'GOT AI:55/O;S:43;'); end;
    [Test] procedure OI_P_ByVar_F() begin Lib.Go('OI', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure OI_P_ByVar_V() begin Lib.Go('OI', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_V_Write_F() begin Lib.Go('OD', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure OD_V_Write_V() begin Lib.Go('OD', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_V_Write_L() begin Lib.Go('OD', 'V', 'Write', 'L', 'GOT AD:7/M;S:43;'); end;
    [Test] procedure OD_V_FindLast_F() begin Lib.Go('OD', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure OD_V_FindLast_V() begin Lib.Go('OD', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_V_FindLast_L() begin Lib.Go('OD', 'V', 'FindLast', 'L', 'GOT AD:45/OLD;S:43;'); end;
    [Test] procedure OD_V_Clear_F() begin Lib.Go('OD', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure OD_V_Clear_V() begin Lib.Go('OD', 'V', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure OD_V_Clear_L() begin Lib.Go('OD', 'V', 'Clear', 'L', 'GOT AD:0/;S:43;'); end;
    [Test] procedure OD_V_SetRange_F() begin Lib.Go('OD', 'V', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure OD_V_SetRange_V() begin Lib.Go('OD', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure OD_V_Assign_F() begin Lib.Go('OD', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure OD_V_Assign_V() begin Lib.Go('OD', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_V_Assign_L() begin Lib.Go('OD', 'V', 'Assign', 'L', 'GOT AD:55/O;S:43;'); end;
    [Test] procedure OD_V_ByVar_F() begin Lib.Go('OD', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure OD_V_ByVar_V() begin Lib.Go('OD', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_P_Write_F() begin Lib.Go('OD', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure OD_P_Write_V() begin Lib.Go('OD', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_P_Write_L() begin Lib.Go('OD', 'P', 'Write', 'L', 'GOT AD:7/M;S:43;'); end;
    [Test] procedure OD_P_FindLast_F() begin Lib.Go('OD', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure OD_P_FindLast_V() begin Lib.Go('OD', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_P_FindLast_L() begin Lib.Go('OD', 'P', 'FindLast', 'L', 'GOT AD:45/OLD;S:43;'); end;
    [Test] procedure OD_P_Clear_F() begin Lib.Go('OD', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure OD_P_Clear_V() begin Lib.Go('OD', 'P', 'Clear', 'V', 'GOT b:Serial: 40..50/Name;a:/Id R:/Id;S:43;'); end;
    [Test] procedure OD_P_Clear_L() begin Lib.Go('OD', 'P', 'Clear', 'L', 'GOT AD:0/;S:43;'); end;
    [Test] procedure OD_P_SetRange_F() begin Lib.Go('OD', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure OD_P_SetRange_V() begin Lib.Go('OD', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure OD_P_Assign_F() begin Lib.Go('OD', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure OD_P_Assign_V() begin Lib.Go('OD', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OD_P_Assign_L() begin Lib.Go('OD', 'P', 'Assign', 'L', 'GOT AD:55/O;S:43;'); end;
    [Test] procedure OD_P_ByVar_F() begin Lib.Go('OD', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure OD_P_ByVar_V() begin Lib.Go('OD', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
codeunit 50128 "XN Sh BM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure BM_V_Write_F() begin Lib.Go('BM', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BM_V_Write_V() begin Lib.Go('BM', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_V_Write_L() begin Lib.Go('BM', 'V', 'Write', 'L', 'GOT OM:7/M;S:43;'); end;
    [Test] procedure BM_V_FindLast_F() begin Lib.Go('BM', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BM_V_FindLast_V() begin Lib.Go('BM', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_V_FindLast_L() begin Lib.Go('BM', 'V', 'FindLast', 'L', 'GOT OM:45/OLD;S:43;'); end;
    [Test] procedure BM_V_Clear_F() begin Lib.Go('BM', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BM_V_Clear_L() begin Lib.Go('BM', 'V', 'Clear', 'L', 'GOT OM:0/;S:43;'); end;
    [Test] procedure BM_V_SetRange_V() begin Lib.Go('BM', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BM_V_Assign_F() begin Lib.Go('BM', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BM_V_Assign_V() begin Lib.Go('BM', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_V_Assign_L() begin Lib.Go('BM', 'V', 'Assign', 'L', 'GOT OM:55/O;S:43;'); end;
    [Test] procedure BM_V_ByVar_F() begin Lib.Go('BM', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BM_V_ByVar_V() begin Lib.Go('BM', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_P_Write_F() begin Lib.Go('BM', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure BM_P_Write_V() begin Lib.Go('BM', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_P_Write_L() begin Lib.Go('BM', 'P', 'Write', 'L', 'GOT OM:7/M;S:43;'); end;
    [Test] procedure BM_P_FindLast_F() begin Lib.Go('BM', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure BM_P_FindLast_V() begin Lib.Go('BM', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_P_FindLast_L() begin Lib.Go('BM', 'P', 'FindLast', 'L', 'GOT OM:45/OLD;S:43;'); end;
    [Test] procedure BM_P_Clear_F() begin Lib.Go('BM', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure BM_P_Clear_L() begin Lib.Go('BM', 'P', 'Clear', 'L', 'GOT OM:0/;S:43;'); end;
    [Test] procedure BM_P_SetRange_F() begin Lib.Go('BM', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure BM_P_SetRange_V() begin Lib.Go('BM', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure BM_P_Assign_F() begin Lib.Go('BM', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure BM_P_Assign_V() begin Lib.Go('BM', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure BM_P_Assign_L() begin Lib.Go('BM', 'P', 'Assign', 'L', 'GOT OM:55/O;S:43;'); end;
    [Test] procedure BM_P_ByVar_F() begin Lib.Go('BM', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure BM_P_ByVar_V() begin Lib.Go('BM', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
codeunit 50129 "XN Sh OM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Lib: Codeunit "XN Sh Lib";
    [Test] procedure OM_V_Write_F() begin Lib.Go('OM', 'V', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure OM_V_Write_V() begin Lib.Go('OM', 'V', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_V_Write_L() begin Lib.Go('OM', 'V', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure OM_V_FindLast_F() begin Lib.Go('OM', 'V', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure OM_V_FindLast_V() begin Lib.Go('OM', 'V', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_V_Clear_F() begin Lib.Go('OM', 'V', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure OM_V_SetRange_V() begin Lib.Go('OM', 'V', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure OM_V_Assign_F() begin Lib.Go('OM', 'V', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure OM_V_Assign_V() begin Lib.Go('OM', 'V', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_V_Assign_L() begin Lib.Go('OM', 'V', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure OM_V_ByVar_F() begin Lib.Go('OM', 'V', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure OM_V_ByVar_V() begin Lib.Go('OM', 'V', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_P_Write_F() begin Lib.Go('OM', 'P', 'Write', 'F', 'GOT b:43/M;a:7/M R:43/M;S:43;'); end;
    [Test] procedure OM_P_Write_V() begin Lib.Go('OM', 'P', 'Write', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_P_Write_L() begin Lib.Go('OM', 'P', 'Write', 'L', 'GOT S:43;'); end;
    [Test] procedure OM_P_FindLast_F() begin Lib.Go('OM', 'P', 'FindLast', 'F', 'GOT b:43/M;a:45/OLD R:43/M;S:43;'); end;
    [Test] procedure OM_P_FindLast_V() begin Lib.Go('OM', 'P', 'FindLast', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_P_FindLast_L() begin Lib.Go('OM', 'P', 'FindLast', 'L', 'GOT S:43;'); end;
    [Test] procedure OM_P_Clear_F() begin Lib.Go('OM', 'P', 'Clear', 'F', 'GOT b:43/M;a:0/ R:43/M;S:43;'); end;
    [Test] procedure OM_P_Clear_L() begin Lib.Go('OM', 'P', 'Clear', 'L', 'GOT S:43;'); end;
    [Test] procedure OM_P_SetRange_F() begin Lib.Go('OM', 'P', 'SetRange', 'F', 'GOT b:43/M;a:43/M R:43/M;S:43;'); end;
    [Test] procedure OM_P_SetRange_V() begin Lib.Go('OM', 'P', 'SetRange', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 1..99/Name R:Serial: 1..99/Name;S:43;'); end;
    [Test] procedure OM_P_Assign_F() begin Lib.Go('OM', 'P', 'Assign', 'F', 'GOT b:43/M;a:55/O R:43/M;S:43;'); end;
    [Test] procedure OM_P_Assign_V() begin Lib.Go('OM', 'P', 'Assign', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
    [Test] procedure OM_P_Assign_L() begin Lib.Go('OM', 'P', 'Assign', 'L', 'GOT S:43;'); end;
    [Test] procedure OM_P_ByVar_F() begin Lib.Go('OM', 'P', 'ByVar', 'F', 'GOT b:43/M;a:77/M R:43/M;S:43;'); end;
    [Test] procedure OM_P_ByVar_V() begin Lib.Go('OM', 'P', 'ByVar', 'V', 'GOT b:Serial: 40..50/Name;a:Serial: 40..50/Name R:Serial: 40..50/Name;S:43;'); end;
}
