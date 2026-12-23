table 50100 "MG Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[100]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 50101 "MG Counter"
{
    var
        V: Text;

    procedure Add(Tag: Text)
    begin
        V += Tag;
    end;

    procedure Get(): Text
    begin
        exit(V);
    end;
}

codeunit 50102 "MG Cfg"
{
    SingleInstance = true;

    var
        Owner: Text;
        Where: Text;
        Close: Text;
        Site: Text;
        Kind: Text;
        Phase: Text;
        Lines: Text;
        HandlerOk: Boolean;

    procedure Globals(NewOwner: Text; NewWhere: Text; NewClose: Text; Ok: Boolean)
    begin
        Owner := NewOwner;
        Where := NewWhere;
        Close := NewClose;
        Site := '';
        HandlerOk := Ok;
        Lines := '';
    end;

    procedure Errors(NewSite: Text; NewKind: Text; NewPhase: Text)
    begin
        Owner := '';
        Site := NewSite;
        Kind := NewKind;
        Phase := NewPhase;
        HandlerOk := false;
        Lines := '';
    end;

    procedure Again()
    begin
        Site := '';
        HandlerOk := true;
        Lines := '';
    end;

    procedure Ok(): Boolean
    begin
        exit(HandlerOk);
    end;

    procedure IsOwner(O: Text): Boolean
    begin
        exit(Owner = O);
    end;

    procedure Changes(P: Text): Boolean
    begin
        exit((Where = P) or (Where = 'B'));
    end;

    procedure Closes(C: Text): Boolean
    begin
        exit(Close = C);
    end;

    procedure Note(S: Text)
    begin
        if Lines <> '' then
            Lines += ',';
        Lines += S;
    end;

    procedure Trace(): Text
    begin
        exit(Lines);
    end;

    // Logs the slot; raises the configured error when the slot is the configured site and phase.
    procedure Hit(Slot: Text; Ph: Text)
    var
        R: Record "MG Row";
    begin
        Note(Slot + '.' + Ph);
        if (Slot <> Site) or (Ph <> Phase) then
            exit;
        case Kind of
            'Error':
                Error('boom');
            'Empty':
                Error('');
            'TestField':
                R.TestField(Name);
            'FieldError':
                R.FieldError(Name);
            'Get':
                R.Get('NOPE');
            'Insert':
                begin
                    R."No." := '1';
                    R.Insert();
                    Note('past');
                end;
            'Modify':
                begin
                    R."No." := 'NOPE';
                    R.Modify();
                    Note('past');
                end;
            'Confirm':
                if Confirm('Sure?') then;
        end;
    end;
}

page 50100 "MG Globals"
{
    PageType = Card;
    SourceTable = "MG Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Change('O');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if not Cfg.IsOwner('P') then
            exit(true);
        Cfg.Note('P.q');
        if Cfg.Changes('Q') then
            Change('Q');
        if Cfg.Closes('EQ') then
            Error('boomQ');
        exit(not Cfg.Closes('R'));
    end;

    trigger OnClosePage()
    begin
        if not Cfg.IsOwner('P') then
            exit;
        Cfg.Note('P.c');
        if Cfg.Changes('C') then
            Change('C');
        if Cfg.Closes('EC') then
            Error('boomC');
    end;

    procedure Share(var L: List of [Text]; var D: Dictionary of [Integer, Text]; var J: JsonObject; var C: Codeunit "MG Counter")
    begin
        GList := L;
        GDict := D;
        GJson := J;
        GCu := C;
    end;

    procedure Change(Tag: Text)
    begin
        GInt += 1;
        GText += Tag;
        GRec."No." := CopyStr(Tag, 1, 20);
        GRec.Name += Tag;
        GRec.SetFilter(Name, GText);
        GTmp.Reset();
        GTmp."No." := Format(GTmp.Count() + 1);
        GTmp.Name := CopyStr(Tag, 1, 100);
        GTmp.Insert();
        GList.Add(Tag);
        GDict.Set(GDict.Count() + 1, Tag);
        GArr[1] += Tag;
        GCu.Add(Tag);
        GJson.Add('k' + Format(GJson.Keys().Count() + 1), Tag);
    end;

    procedure Dump(): Text
    var
        S: Text;
        V: Text;
        K: Integer;
        J: Text;
    begin
        S := 'int=' + Format(GInt) + ' text=' + GText + ' rec=' + GRec."No." + '/' + GRec.Name + '/' + GRec.GetFilter(Name);
        S += ' tmp=';
        GTmp.Reset();
        if GTmp.FindSet() then
            repeat
                S += GTmp.Name;
            until GTmp.Next() = 0;
        S += ' list=';
        foreach V in GList do
            S += V;
        S += ' dict=';
        foreach K in GDict.Keys() do
            S += GDict.Get(K);
        GJson.WriteTo(J);
        S += ' arr=' + GArr[1] + ' cu=' + GCu.Get() + ' json=' + J;
        exit(S);
    end;

    var
        Cfg: Codeunit "MG Cfg";
        GInt: Integer;
        GText: Text;
        GRec: Record "MG Row";
        GTmp: Record "MG Row" temporary;
        GList: List of [Text];
        GDict: Dictionary of [Integer, Text];
        GArr: array[3] of Text;
        GCu: Codeunit "MG Counter";
        GJson: JsonObject;
}

pageextension 50100 "MG Globals X" extends "MG Globals"
{
    trigger OnOpenPage()
    begin
        XChange('O');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if not Cfg.IsOwner('X') then
            exit(true);
        Cfg.Note('X.q');
        if Cfg.Changes('Q') then
            XChange('Q');
        if Cfg.Closes('EQ') then
            Error('boomQ');
        exit(not Cfg.Closes('R'));
    end;

    trigger OnClosePage()
    begin
        if not Cfg.IsOwner('X') then
            exit;
        Cfg.Note('X.c');
        if Cfg.Changes('C') then
            XChange('C');
        if Cfg.Closes('EC') then
            Error('boomC');
    end;

    procedure XShare(var L: List of [Text]; var D: Dictionary of [Integer, Text]; var J: JsonObject; var C: Codeunit "MG Counter")
    begin
        GList := L;
        GDict := D;
        GJson := J;
        GCu := C;
    end;

    procedure XChange(Tag: Text)
    begin
        GInt += 1;
        GText += Tag;
        GRec."No." := CopyStr(Tag, 1, 20);
        GRec.Name += Tag;
        GRec.SetFilter(Name, GText);
        GTmp.Reset();
        GTmp."No." := Format(GTmp.Count() + 1);
        GTmp.Name := CopyStr(Tag, 1, 100);
        GTmp.Insert();
        GList.Add(Tag);
        GDict.Set(GDict.Count() + 1, Tag);
        GArr[1] += Tag;
        GCu.Add(Tag);
        GJson.Add('k' + Format(GJson.Keys().Count() + 1), Tag);
    end;

    procedure XDump(): Text
    var
        S: Text;
        V: Text;
        K: Integer;
        J: Text;
    begin
        S := 'int=' + Format(GInt) + ' text=' + GText + ' rec=' + GRec."No." + '/' + GRec.Name + '/' + GRec.GetFilter(Name);
        S += ' tmp=';
        GTmp.Reset();
        if GTmp.FindSet() then
            repeat
                S += GTmp.Name;
            until GTmp.Next() = 0;
        S += ' list=';
        foreach V in GList do
            S += V;
        S += ' dict=';
        foreach K in GDict.Keys() do
            S += GDict.Get(K);
        GJson.WriteTo(J);
        S += ' arr=' + GArr[1] + ' cu=' + GCu.Get() + ' json=' + J;
        exit(S);
    end;

    var
        Cfg: Codeunit "MG Cfg";
        GInt: Integer;
        GText: Text;
        GRec: Record "MG Row";
        GTmp: Record "MG Row" temporary;
        GList: List of [Text];
        GDict: Dictionary of [Integer, Text];
        GArr: array[3] of Text;
        GCu: Codeunit "MG Counter";
        GJson: JsonObject;
}

page 50101 "MG Host"
{
    PageType = Card;
    SourceTable = "MG Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(A; "MG Part A") { ApplicationArea = All; }
            part(B; "MG Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Cfg.Note('H.o');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Cfg.Hit('H', 'q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H', 'c');
    end;

    var
        Cfg: Codeunit "MG Cfg";
}

pageextension 50101 "MG Host X" extends "MG Host"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Cfg.Hit('X', 'q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('X', 'c');
    end;

    var
        Cfg: Codeunit "MG Cfg";
}

page 50102 "MG Part A"
{
    PageType = ListPart;
    SourceTable = "MG Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Cfg.Note('A.o');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Cfg.Hit('A', 'q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('A', 'c');
    end;

    var
        Cfg: Codeunit "MG Cfg";
}

page 50103 "MG Part B"
{
    PageType = ListPart;
    SourceTable = "MG Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Cfg.Note('B.o');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Cfg.Hit('B', 'q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('B', 'c');
    end;

    var
        Cfg: Codeunit "MG Cfg";
}

codeunit 50103 "MG Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"MG Host", 'OnQueryClosePageEvent', '', false, false)]
    local procedure SHQ(var Rec: Record "MG Row"; var AllowClose: Boolean)
    var
        Cfg: Codeunit "MG Cfg";
    begin
        Cfg.Hit('SH', 'q');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MG Host", 'OnClosePageEvent', '', false, false)]
    local procedure SHC(var Rec: Record "MG Row")
    var
        Cfg: Codeunit "MG Cfg";
    begin
        Cfg.Hit('SH', 'c');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MG Part A", 'OnQueryClosePageEvent', '', false, false)]
    local procedure SAQ(var Rec: Record "MG Row"; var AllowClose: Boolean)
    var
        Cfg: Codeunit "MG Cfg";
    begin
        Cfg.Hit('SA', 'q');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MG Part A", 'OnClosePageEvent', '', false, false)]
    local procedure SAC(var Rec: Record "MG Row")
    var
        Cfg: Codeunit "MG Cfg";
    begin
        Cfg.Hit('SA', 'c');
    end;
}
