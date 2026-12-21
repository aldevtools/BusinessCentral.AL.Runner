table 94900 "RR Head"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Link No."; Code[20]) { }
        field(3; Plain; Code[20]) { }
        field(4; Cmd; Text[50])
        {
            trigger OnValidate()
            var
                Ops: Codeunit "RR Ops";
            begin
                Ops.Run(Rec, Cmd);
            end;
        }
        field(5; "Cmd Sub"; Text[50])
        {
            trigger OnValidate()
            var
                Ops: Codeunit "RR Ops";
            begin
                Ops.Run(Rec, "Cmd Sub");
            end;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 94901 "RR Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
        field(4; Qty; Integer) { }
        field(5; "Det Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("RR Detail" where("Head No." = field("Head No."), Book = field(Book)));
            Editable = false;
        }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

table 94902 "RR Detail"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; Seq; Integer) { }
    }
    keys { key(PK; "Head No.", Book, Seq) { Clustered = true; } }
}

codeunit 94910 "RR Ops"
{
    procedure Run(var Head: Record "RR Head"; Cmd: Text)
    var
        Line: Record "RR Line";
        One: Record "RR Line";
        Other: Record "RR Line";
        Op: Text;
        Arg: Text;
        P: Integer;
        N: Integer;
    begin
        P := StrPos(Cmd, ':');
        if P > 0 then begin
            Op := CopyStr(Cmd, 1, P - 1);
            Arg := CopyStr(Cmd, P + 1);
        end else
            Op := Cmd;
        Line.SetRange("Head No.", Head."No.");
        case Op of
            'NONE':
                N := Line.Count();
            'EXTW', 'SUBW', '':
                ;
            'MODALL':
                Line.ModifyAll("Group Code", 'NEW');
            'MOD':
                begin
                    One.Get(Head."No.", CopyStr(Arg, 1, 10));
                    One."Group Code" := 'NEW';
                    One.Modify();
                end;
            'INS':
                begin
                    One.Init();
                    One."Head No." := Head."No.";
                    One.Book := CopyStr(Arg, 1, 10);
                    One."Group Code" := 'NEW';
                    One.Qty := 99;
                    One.Insert();
                end;
            'DEL':
                begin
                    One.Get(Head."No.", CopyStr(Arg, 1, 10));
                    One.Delete();
                end;
            'REN':
                begin
                    One.Get(Head."No.", CopyStr(Arg, 1, 10));
                    One.Rename(Head."No.", CopyStr(Arg, 1, 9) + 'R');
                end;
            'DELALL':
                Line.DeleteAll();
            'DELFLT':
                begin
                    Line.SetFilter(Book, Arg);
                    Line.DeleteAll();
                end;
            'DET':
                AddDetails(Head."No.");
            'MODALLDET':
                begin
                    Line.ModifyAll("Group Code", 'NEW');
                    AddDetails(Head."No.");
                end;
            'RELINK':
                Head."Link No." := 'H3';
            'RELINKMODNEW':
                begin
                    Other.SetRange("Head No.", 'H3');
                    Other.ModifyAll("Group Code", 'NEW');
                    Head."Link No." := 'H3';
                end;
            'RELINKMODOLD':
                begin
                    Line.ModifyAll("Group Code", 'NEW');
                    Head."Link No." := 'H3';
                end;
            'CC':
                ChangeCo(Head."No.", Arg);
            else
                Error('RR Ops: unknown command %1', Cmd);
        end;
    end;

    local procedure AddDetails(HeadNo: Code[20])
    var
        Line: Record "RR Line";
        Det: Record "RR Detail";
    begin
        Line.SetRange("Head No.", HeadNo);
        if Line.FindSet() then
            repeat
                Det.Init();
                Det."Head No." := Line."Head No.";
                Det.Book := Line.Book;
                Det.Seq := 90;
                Det.Insert();
            until Line.Next() = 0;
    end;

    procedure OtherCompany(): Text
    var
        Co: Record Company;
    begin
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindFirst() then
            exit(Co.Name);
        exit('');
    end;

    local procedure ChangeCo(HeadNo: Code[20]; Arg: Text)
    var
        Line: Record "RR Line";
        Target: Text;
    begin
        if Arg = 'SAME' then
            Target := CompanyName()
        else
            Target := OtherCompany();
        Line.ChangeCompany(Target);
        Line.SetRange("Head No.", HeadNo);
        if Arg = 'INS' then begin
            Line.Init();
            Line."Head No." := HeadNo;
            Line.Book := 'Z9';
            Line."Group Code" := 'NEW';
            Line.Insert();
        end else
            Line.ModifyAll("Group Code", 'NEW');
    end;
}

codeunit 94911 "RR Sub"
{
    var
        Log: Codeunit "SH Trace";

    [EventSubscriber(ObjectType::Table, Database::"RR Head", 'OnAfterValidateEvent', 'Cmd Sub', false, false)]
    local procedure OnCmdSub(var Rec: Record "RR Head"; var xRec: Record "RR Head"; CurrFieldNo: Integer)
    var
        Line: Record "RR Line";
    begin
        Log.Add('sub');
        if Rec."Cmd Sub" = 'SUBW' then begin
            Line.SetRange("Head No.", Rec."No.");
            Line.ModifyAll("Group Code", 'NEW');
        end;
    end;
}

page 94920 "RR Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c' + Rec.Book);
    end;
}

page 94921 "RR Lines X"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
                field("Det Count"; Rec."Det Count") { }
                field(PV; PgVar) { }
            }
        }
    }
    var
        PgVar: Text;

    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Rec.CalcFields("Det Count");
        Rec."Group Code" := CopyStr(Rec."Group Code" + '*', 1, 20);
        PgVar := 'pv-' + Rec.Book;
        Log.Add('r' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c' + Rec.Book);
    end;
}

page 94922 "RR Lines Desc"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Line";
    SourceTableView = sorting("Head No.", Book) order(descending);
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c' + Rec.Book);
    end;
}

page 94930 "RR Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;
}

page 94931 "RR Card X"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines X")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;
}

page 94932 "RR Card Desc"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines Desc")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;
}

page 94933 "RR Card Const"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines")
            {
                SubPageLink = "Head No." = const('H2');
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;
}

page 94934 "RR Card Flt"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines")
            {
                SubPageLink = "Head No." = filter('H1|H2');
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;
}

page 94935 "RR Card Tmp"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;

    trigger OnOpenPage()
    var
        Head: Record "RR Head";
    begin
        if Head.FindSet() then
            repeat
                Rec := Head;
                Rec.Insert();
            until Head.Next() = 0;
    end;
}

page 94936 "RR Card E"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RR Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Plain; Rec.Plain) { }
                field(Cmd; Rec.Cmd) { }
                field("Cmd Sub"; Rec."Cmd Sub") { }
                field(PgPlain; PgPlainV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPlainV);
                    end;
                }
                field(PgPartUpd; PgPartUpdV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgPartUpdV);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(PgUpdBefore; PgUpdBeforeV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        CurrPage.Update(false);
                        Ops.Run(Rec, PgUpdBeforeV);
                    end;
                }
                field(PgUpdAfter; PgUpdAfterV)
                {
                    trigger OnValidate()
                    var
                        Ops: Codeunit "RR Ops";
                    begin
                        Ops.Run(Rec, PgUpdAfterV);
                        CurrPage.Update(false);
                    end;
                }
            }
            part(Lines; "RR Lines")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
        }
    }
    var
        PgPlainV: Text;
        PgPartUpdV: Text;
        PgUpdBeforeV: Text;
        PgUpdAfterV: Text;
}

pageextension 94950 "RR Card E Ext" extends "RR Card E"
{
    layout
    {
        modify(Cmd)
        {
            trigger OnAfterValidate()
            var
                Ops: Codeunit "RR Ops";
                Log: Codeunit "SH Trace";
            begin
                Log.Add('ext');
                if Rec.Cmd = 'EXTW' then
                    Ops.Run(Rec, 'MODALL');
            end;
        }
    }
}

codeunit 94960 "RR S1 Counts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S1_N1_Ctl_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_Mod_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('1 set MOD:B01', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_Ins_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_Ctl_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_NoWriteVal_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_Mod_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('2 set MOD:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N1_Ins_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(1, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_Ctl_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_Mod_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('1 set MOD:B01', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_Ins_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_Ctl_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_NoWriteVal_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_Mod_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('2 set MOD:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N2_Ins_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(2, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_Ctl_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_Mod_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('1 set MOD:B01', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_Ins_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_Ctl_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_NoWriteVal_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_Mod_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('2 set MOD:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N5_Ins_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_Ctl_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_Mod_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('1 set MOD:B01', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_Ins_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_Ctl_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_NoWriteVal_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_Mod_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('2 set MOD:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N20_Ins_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(20, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_Ctl_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_Mod_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('1 set MOD:B01', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_Ins_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_Ctl_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_NoWriteVal_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_Mod_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B01');
        Observer.Observe('2 set MOD:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S1_N60_Ins_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94961 "RR S2 Typed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S2_Row_Plain()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 type', Lg());
        Observer.Observe('3 st', Stored());
        Host."Plain".SetValue('Z');
        Observer.Observe('4 set Z', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_Row_NoWriteVal()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 type', Lg());
        Observer.Observe('3 st', Stored());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('4 set NONE', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_Row_ModAll()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 type', Lg());
        Observer.Observe('3 st', Stored());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('4 set MODALL', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_Row_ModOther()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 type', Lg());
        Observer.Observe('3 st', Stored());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('4 set MOD:B02', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_Row_ThenPartNext()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 type', Lg());
        Observer.Observe('3 st', Stored());
        B := Host.Lines.Next();
        Observer.Observe('4 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 st', Stored());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_Row_ThenClose()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 type', Lg());
        Observer.Observe('3 st', Stored());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_NewRow_Plain()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines.New();
        Host.Lines.Book.SetValue('NEW1');
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 typenew', Lg());
        Observer.Observe('3 st', Stored());
        Host."Plain".SetValue('Z');
        Observer.Observe('4 set Z', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_NewRow_NoWriteVal()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines.New();
        Host.Lines.Book.SetValue('NEW1');
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 typenew', Lg());
        Observer.Observe('3 st', Stored());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('4 set NONE', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_NewRow_ModAll()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines.New();
        Host.Lines.Book.SetValue('NEW1');
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 typenew', Lg());
        Observer.Observe('3 st', Stored());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('4 set MODALL', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_NewRow_ModOther()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines.New();
        Host.Lines.Book.SetValue('NEW1');
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 typenew', Lg());
        Observer.Observe('3 st', Stored());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('4 set MOD:B02', Lg());
        Observer.Observe('5 st', Stored());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_NewRow_ThenPartNext()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines.New();
        Host.Lines.Book.SetValue('NEW1');
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 typenew', Lg());
        Observer.Observe('3 st', Stored());
        B := Host.Lines.Next();
        Observer.Observe('4 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 st', Stored());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S2_NewRow_ThenClose()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host.Lines.New();
        Host.Lines.Book.SetValue('NEW1');
        Host.Lines."Group Code".SetValue('TYPED');
        Observer.Observe('2 typenew', Lg());
        Observer.Observe('3 st', Stored());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94962 "RR S3 Followups"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S3_ModAll_Plain2_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Host."Plain".SetValue('Z2');
        Observer.Observe('2 set Z2', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_ModAll_CmdNone2_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_ModAll_Move_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        B := Host.Next();
        Observer.Observe('2 hnext', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        B := Host.Previous();
        Observer.Observe('5 hprev', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_ModAll_Plain2_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Host."Plain".SetValue('Z2');
        Observer.Observe('3 set Z2', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_ModAll_CmdNone2_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('3 set NONE', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_ModAll_Move_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        B := Host.Next();
        Observer.Observe('3 hnext', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        B := Host.Previous();
        Observer.Observe('6 hprev', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('7 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('8 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_Ctl_Plain2_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Host."Plain".SetValue('Z2');
        Observer.Observe('2 set Z2', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_Ctl_CmdNone2_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_Ctl_Move_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        B := Host.Next();
        Observer.Observe('2 hnext', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        B := Host.Previous();
        Observer.Observe('5 hprev', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('6 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('7 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_Ctl_Plain2_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Host."Plain".SetValue('Z2');
        Observer.Observe('3 set Z2', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_Ctl_CmdNone2_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('3 set NONE', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S3_Ctl_Move_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        B := Host.Next();
        Observer.Observe('3 hnext', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        B := Host.Previous();
        Observer.Observe('6 hprev', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Observer.Observe('7 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('8 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94963 "RR S4 PartValues"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurX(var Host: TestPage "RR Card X"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value() + '/' + Host.Lines."Det Count".Value() + '/' + Host.Lines.PV.Value();
    end;

    local procedure CurX(var Host: TestPage "RR Card X"): Text
    var
        R: Text;
    begin
        if not TryCurX(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsX(var Host: TestPage "RR Card X") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value() + '/' + Host.Lines."Det Count".Value() + '/' + Host.Lines.PV.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S4_Ctl_Row1()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_Ctl_Row2()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurX(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('3 set Z', Lg());
        Observer.Observe('4 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_NoWriteVal_Row1()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_NoWriteVal_Row2()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('3 set NONE', Lg());
        Observer.Observe('4 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_ModAll_Row1()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_ModAll_Row2()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('3 set MODALL', Lg());
        Observer.Observe('4 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_ModAll_NoRead()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_Det_Row1()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DET');
        Observer.Observe('2 set DET', Lg());
        Observer.Observe('3 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_Det_Row2()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DET');
        Observer.Observe('3 set DET', Lg());
        Observer.Observe('4 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_Det_NoRead()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('DET');
        Observer.Observe('1 set DET', Lg());
        Observer.Observe('2 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_ModAllDet_Row1()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALLDET');
        Observer.Observe('2 set MODALLDET', Lg());
        Observer.Observe('3 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S4_ModAllDet_Row2()
    var
        Host: TestPage "RR Card X";
        B: Boolean;
    begin
        Initialize(3, true);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurX(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurX(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALLDET');
        Observer.Observe('3 set MODALLDET', Lg());
        Observer.Observe('4 rd', CurX(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsX(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94964 "RR S5 Updates"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S5_PgPlain_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgPlain".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgPlain_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."PgPlain".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgPartUpd_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgPartUpd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgPartUpd_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."PgPartUpd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdBefore_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgUpdBefore".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdBefore_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."PgUpdBefore".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdAfter_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgUpdAfter".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdAfter_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."PgUpdAfter".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgPlain_NoWrite()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgPlain".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgPartUpd_NoWrite()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgPartUpd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdBefore_NoWrite()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgUpdBefore".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdAfter_NoWrite()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgUpdAfter".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdBefore_Ins_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgUpdBefore".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgUpdAfter_Del_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgUpdAfter".SetValue('DEL:B02');
        Observer.Observe('1 set DEL:B02', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S5_PgPartUpd_Mod_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."PgPartUpd".SetValue('MOD:B02');
        Observer.Observe('1 set MOD:B02', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94965 "RR S6 Relink"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S6_Relink_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RELINK');
        Observer.Observe('1 set RELINK', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_Relink_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('RELINK');
        Observer.Observe('2 set RELINK', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_RelinkModNew_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RELINKMODNEW');
        Observer.Observe('1 set RELINKMODNEW', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_RelinkModNew_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('RELINKMODNEW');
        Observer.Observe('2 set RELINKMODNEW', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_RelinkModOld_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RELINKMODOLD');
        Observer.Observe('1 set RELINKMODOLD', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_RelinkModOld_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('RELINKMODOLD');
        Observer.Observe('2 set RELINKMODOLD', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_LinkField_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Link No.".SetValue('H3');
        Observer.Observe('1 set H3', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S6_LinkField_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Link No.".SetValue('H3');
        Observer.Observe('2 set H3', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94966 "RR S7 RenameDelete"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S7_Cmd_REN_B02_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('REN:B02');
        Observer.Observe('2 set REN:B02', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_REN_B02_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('REN:B02');
        Observer.Observe('3 set REN:B02', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_REN_B01_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('REN:B01');
        Observer.Observe('2 set REN:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_REN_B01_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('REN:B01');
        Observer.Observe('3 set REN:B01', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_REN_B04_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('REN:B04');
        Observer.Observe('2 set REN:B04', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_REN_B04_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('REN:B04');
        Observer.Observe('3 set REN:B04', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B02_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B02');
        Observer.Observe('2 set DEL:B02', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B02_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B02');
        Observer.Observe('3 set DEL:B02', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B04_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B04');
        Observer.Observe('2 set DEL:B04', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B04_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B04');
        Observer.Observe('3 set DEL:B04', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B01_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B01');
        Observer.Observe('2 set DEL:B01', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B01_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B01');
        Observer.Observe('3 set DEL:B01', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELFLT_B01_B03_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DELFLT:B01|B03');
        Observer.Observe('2 set DELFLT:B01|B03', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELFLT_B01_B03_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DELFLT:B01|B03');
        Observer.Observe('3 set DELFLT:B01|B03', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELFLT_B02_B03_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DELFLT:B02|B03');
        Observer.Observe('2 set DELFLT:B02|B03', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELFLT_B02_B03_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DELFLT:B02|B03');
        Observer.Observe('3 set DELFLT:B02|B03', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELALL_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DELALL');
        Observer.Observe('2 set DELALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELALL_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DELALL');
        Observer.Observe('3 set DELALL', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_MODALL_Row1()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_MODALL_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('3 set MODALL', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_UpdAfter_DEL_B02_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."PgUpdAfter".SetValue('DEL:B02');
        Observer.Observe('3 set DEL:B02', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_UpdAfter_DEL_B04_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."PgUpdAfter".SetValue('DEL:B04');
        Observer.Observe('3 set DEL:B04', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_UpdAfter_REN_B02_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."PgUpdAfter".SetValue('REN:B02');
        Observer.Observe('3 set REN:B02', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_UpdAfter_DELALL_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."PgUpdAfter".SetValue('DELALL');
        Observer.Observe('3 set DELALL', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_UpdBefore_DEL_B02_Row2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurC(Host) + ' | ' + Lg());
        Host."PgUpdBefore".SetValue('DEL:B02');
        Observer.Observe('3 set DEL:B02', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DEL_B02_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('DEL:B02');
        Observer.Observe('1 set DEL:B02', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_REN_B02_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('REN:B02');
        Observer.Observe('1 set REN:B02', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S7_Cmd_DELALL_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('DELALL');
        Observer.Observe('1 set DELALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94967 "RR S8 Hosts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [TryFunction]
    local procedure TryCurT(var Host: TestPage "RR Card Tmp"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurT(var Host: TestPage "RR Card Tmp"): Text
    var
        R: Text;
    begin
        if not TryCurT(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsT(var Host: TestPage "RR Card Tmp") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [TryFunction]
    local procedure TryCurE(var Host: TestPage "RR Card E"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurE(var Host: TestPage "RR Card E"): Text
    var
        R: Text;
    begin
        if not TryCurE(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsE(var Host: TestPage "RR Card E") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S8_New_Plain_Rd()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenNew();
        Observer.Observe('open', Lg());
        Host."No.".SetValue('N1');
        Observer.Observe('1 set N1', Lg());
        Host."Link No.".SetValue('N1');
        Observer.Observe('2 set N1', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('4 set Z', Lg());
        Observer.Observe('5 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('6 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_New_Plain_NoRd()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenNew();
        Observer.Observe('open', Lg());
        Host."No.".SetValue('N1');
        Observer.Observe('1 set N1', Lg());
        Host."Link No.".SetValue('N1');
        Observer.Observe('2 set N1', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('3 set Z', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Temp_Plain_NoRead()
    var
        Host: TestPage "RR Card Tmp";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurT(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsT(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Temp_Plain_Read()
    var
        Host: TestPage "RR Card Tmp";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurT(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurT(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsT(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_New_NoWriteVal_Rd()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenNew();
        Observer.Observe('open', Lg());
        Host."No.".SetValue('N1');
        Observer.Observe('1 set N1', Lg());
        Host."Link No.".SetValue('N1');
        Observer.Observe('2 set N1', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('4 set NONE', Lg());
        Observer.Observe('5 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('6 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_New_NoWriteVal_NoRd()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenNew();
        Observer.Observe('open', Lg());
        Host."No.".SetValue('N1');
        Observer.Observe('1 set N1', Lg());
        Host."Link No.".SetValue('N1');
        Observer.Observe('2 set N1', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('3 set NONE', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Temp_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card Tmp";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurT(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsT(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Temp_NoWriteVal_Read()
    var
        Host: TestPage "RR Card Tmp";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurT(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurT(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsT(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_New_ModAll_Rd()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenNew();
        Observer.Observe('open', Lg());
        Host."No.".SetValue('N1');
        Observer.Observe('1 set N1', Lg());
        Host."Link No.".SetValue('N1');
        Observer.Observe('2 set N1', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('4 set MODALL', Lg());
        Observer.Observe('5 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('6 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_New_ModAll_NoRd()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenNew();
        Observer.Observe('open', Lg());
        Host."No.".SetValue('N1');
        Observer.Observe('1 set N1', Lg());
        Host."Link No.".SetValue('N1');
        Observer.Observe('2 set N1', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('3 set MODALL', Lg());
        Observer.Observe('4 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Temp_ModAll_NoRead()
    var
        Host: TestPage "RR Card Tmp";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurT(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsT(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Temp_ModAll_Read()
    var
        Host: TestPage "RR Card Tmp";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurT(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurT(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsT(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_Plain_NoRead()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_Plain_Read()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurE(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_NoWriteVal_Read()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurE(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_ModAll_NoRead()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_ModAll_Read()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurE(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_ExtWrite_NoRead()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('EXTW');
        Observer.Observe('1 set EXTW', Lg());
        Observer.Observe('2 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Ext_ExtWrite_Read()
    var
        Host: TestPage "RR Card E";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurE(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('EXTW');
        Observer.Observe('2 set EXTW', Lg());
        Observer.Observe('3 rd', CurE(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsE(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Sub_NoWriteVal_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd Sub".SetValue('NONE');
        Observer.Observe('1 set NONE', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Sub_NoWriteVal_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd Sub".SetValue('NONE');
        Observer.Observe('2 set NONE', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Sub_ModAll_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd Sub".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Sub_ModAll_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd Sub".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Sub_SubWrite_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd Sub".SetValue('SUBW');
        Observer.Observe('1 set SUBW', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S8_Sub_SubWrite_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd Sub".SetValue('SUBW');
        Observer.Observe('2 set SUBW', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94968 "RR S9 Views"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurD(var Host: TestPage "RR Card Desc"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurD(var Host: TestPage "RR Card Desc"): Text
    var
        R: Text;
    begin
        if not TryCurD(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsD(var Host: TestPage "RR Card Desc") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [TryFunction]
    local procedure TryCurK(var Host: TestPage "RR Card Const"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurK(var Host: TestPage "RR Card Const"): Text
    var
        R: Text;
    begin
        if not TryCurK(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsK(var Host: TestPage "RR Card Const") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [TryFunction]
    local procedure TryCurF(var Host: TestPage "RR Card Flt"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurF(var Host: TestPage "RR Card Flt"): Text
    var
        R: Text;
    begin
        if not TryCurF(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsF(var Host: TestPage "RR Card Flt") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S9_Desc_Z_NoRead()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_Z_Read()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_MODALL_NoRead()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_MODALL_Read()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_MODALL_Row2()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('3 set MODALL', Lg());
        Observer.Observe('4 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_MOD_B02_NoRead()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('1 set MOD:B02', Lg());
        Observer.Observe('2 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_MOD_B02_Read()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('2 set MOD:B02', Lg());
        Observer.Observe('3 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_INS_B99_NoRead()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_INS_B99_Read()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_DEL_B04_NoRead()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('DEL:B04');
        Observer.Observe('1 set DEL:B04', Lg());
        Observer.Observe('2 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_DEL_B04_Read()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B04');
        Observer.Observe('2 set DEL:B04', Lg());
        Observer.Observe('3 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_DEL_B04_Row2()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B04');
        Observer.Observe('3 set DEL:B04', Lg());
        Observer.Observe('4 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_DEL_B01_NoRead()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('DEL:B01');
        Observer.Observe('1 set DEL:B01', Lg());
        Observer.Observe('2 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_DEL_B01_Read()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B01');
        Observer.Observe('2 set DEL:B01', Lg());
        Observer.Observe('3 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Desc_DEL_B01_Row2()
    var
        Host: TestPage "RR Card Desc";
        B: Boolean;
    begin
        Initialize(4, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurD(Host) + ' | ' + Lg());
        B := Host.Lines.Next();
        Observer.Observe('2 nx', Format(B) + ' ' + CurD(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('DEL:B01');
        Observer.Observe('3 set DEL:B01', Lg());
        Observer.Observe('4 rd', CurD(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsD(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_Z_NoRead()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_Z_Read()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurK(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_MODALL_NoRead()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_MODALL_Read()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurK(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_MOD_B02_NoRead()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('1 set MOD:B02', Lg());
        Observer.Observe('2 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_MOD_B02_Read()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurK(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('2 set MOD:B02', Lg());
        Observer.Observe('3 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_INS_B99_NoRead()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_INS_B99_Read()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurK(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsK(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_Z_NoRead()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('1 set Z', Lg());
        Observer.Observe('2 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_Z_Read()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurF(Host) + ' | ' + Lg());
        Host."Plain".SetValue('Z');
        Observer.Observe('2 set Z', Lg());
        Observer.Observe('3 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_MODALL_NoRead()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('1 set MODALL', Lg());
        Observer.Observe('2 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_MODALL_Read()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurF(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_MOD_B02_NoRead()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('1 set MOD:B02', Lg());
        Observer.Observe('2 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_MOD_B02_Read()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurF(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('MOD:B02');
        Observer.Observe('2 set MOD:B02', Lg());
        Observer.Observe('3 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_INS_B99_NoRead()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('1 set INS:B99', Lg());
        Observer.Observe('2 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Filter_INS_B99_Read()
    var
        Host: TestPage "RR Card Flt";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurF(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('INS:B99');
        Observer.Observe('2 set INS:B99', Lg());
        Observer.Observe('3 rd', CurF(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsF(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_HostMoved_NoRead()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        B := Host.Next();
        Observer.Observe('1 hnext', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('2 set MODALL', Lg());
        Observer.Observe('3 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsK(Host) + ' | ' + Lg());
        Observer.Observe('5 st', Stored());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S9_Const_HostMoved_Read()
    var
        Host: TestPage "RR Card Const";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurK(Host) + ' | ' + Lg());
        B := Host.Next();
        Observer.Observe('2 hnext', Format(B) + ' ' + Host."No.".Value() + ' | ' + Lg());
        Host."Cmd".SetValue('MODALL');
        Observer.Observe('3 set MODALL', Lg());
        Observer.Observe('4 rd', CurK(Host) + ' | ' + Lg());
        Observer.Observe('5 rows', RowsK(Host) + ' | ' + Lg());
        Observer.Observe('6 st', Stored());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}

codeunit 94969 "RR S10 Company"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";
        Ops: Codeunit "RR Ops";

    local procedure Initialize(N: Integer; WithDet: Boolean)
    var
        Head: Record "RR Head";
        Line: Record "RR Line";
        Det: Record "RR Detail";
        Co: Record Company;
        I: Integer;
        J: Integer;
        Book: Text;
    begin
        Det.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        Co.SetFilter(Name, '<>%1', CompanyName());
        if Co.FindSet() then
            repeat
                Line.ChangeCompany(Co.Name);
                Line.DeleteAll();
            until Co.Next() = 0;
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine(CompanyName(), 'H1', 'A01', 'OLD1', 1);
        AddLine(CompanyName(), 'H3', 'X01', 'OLD3', 1);
        AddLine(CompanyName(), 'H3', 'X02', 'OLD3', 2);
        AddLine(CompanyName(), 'N1', 'N01', 'OLD4', 1);
        AddLine(CompanyName(), 'N1', 'N02', 'OLD4', 2);
        for I := 1 to N do begin
            Book := 'B' + CopyStr('0' + Format(I), StrLen(Format(I)), 2);
            AddLine(CompanyName(), 'H2', CopyStr(Book, 1, 10), 'OLD2', I);
            if WithDet then
                for J := 1 to I do begin
                    Det.Init();
                    Det."Head No." := 'H2';
                    Det.Book := CopyStr(Book, 1, 10);
                    Det.Seq := J;
                    Det.Insert();
                end;
        end;
        if Ops.OtherCompany() <> '' then
            AddLine(Ops.OtherCompany(), 'H2', 'B01', 'OTHER', 1);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "RR Head";
    begin
        Head."No." := No;
        Head."Link No." := No;
        Head.Insert();
    end;

    local procedure AddLine(Company: Text; HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "RR Line";
    begin
        Line.ChangeCompany(Company);
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Condense(var L: List of [Text]; News: Integer) Result: Text
    var
        N: Integer;
        T: Text;
    begin
        N := L.Count();
        if N <= 7 then begin
            foreach T in L do
                Result += T + ';';
            exit;
        end;
        Result := 'n=' + Format(N) + ' ' + L.Get(1) + ';' + L.Get(2) + ';' + L.Get(3) + ';..;' + L.Get(N - 1) + ';' + L.Get(N) + '; new=' + Format(News);
    end;

    local procedure Summ(var Line: Record "RR Line") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Line.FindSet() then
            repeat
                L.Add(Line."Head No." + ':' + Line.Book + '=' + Line."Group Code");
                if Line."Group Code" = 'NEW' then
                    News += 1;
            until Line.Next() = 0;
        Result := Condense(L, News);
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "RR Line";
        Head: Record "RR Head";
        Links: Text;
    begin
        Result := Summ(Line);
        if Head.FindSet() then
            repeat
                Links += Head."No." + '>' + Head."Link No." + ',';
            until Head.Next() = 0;
        Result += ' | ' + Links;
    end;

    local procedure StoredOther() Result: Text
    var
        Line: Record "RR Line";
    begin
        if Ops.OtherCompany() = '' then
            exit('no other company');
        Line.ChangeCompany(Ops.OtherCompany());
        Result := Summ(Line);
    end;

    local procedure Lg() Result: Text
    var
        Raw: Text;
        Items: List of [Text];
        T: Text;
        N: Integer;
        R: Integer;
        C: Integer;
        I: Integer;
    begin
        Raw := Log.Take();
        if StrLen(Raw) <= 80 then
            exit(Raw);
        Items := Raw.TrimEnd(';').Split(';');
        N := Items.Count();
        foreach T in Items do begin
            if T.StartsWith('r') then
                R += 1;
            if T.StartsWith('c') then
                C += 1;
        end;
        for I := 1 to 4 do
            Result += Items.Get(I) + ';';
        Result += '..;';
        for I := N - 3 to N do
            Result += Items.Get(I) + ';';
        Result += '[n=' + Format(N) + ' r=' + Format(R) + ' c=' + Format(C) + ']';
    end;

    [TryFunction]
    local procedure TryCurC(var Host: TestPage "RR Card"; var R: Text)
    begin
        R := Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value();
    end;

    local procedure CurC(var Host: TestPage "RR Card"): Text
    var
        R: Text;
    begin
        if not TryCurC(Host, R) then begin
            R := 'ERR ' + GetLastErrorText();
            ClearLastError();
        end;
        exit(R);
    end;

    local procedure RowsC(var Host: TestPage "RR Card") Result: Text
    var
        L: List of [Text];
        News: Integer;
    begin
        if Host.Lines.First() then
            repeat
                L.Add(Host.Lines.Book.Value() + '/' + Host.Lines."Group Code".Value() + '/' + Host.Lines.Qty.Value());
                if Host.Lines."Group Code".Value().StartsWith('NEW') then
                    News += 1;
            until not Host.Lines.Next();
        Result := Condense(L, News);
    end;

    [Test]
    procedure S10_Companies()
    var
        Co: Record Company;
    begin
        Observer.Observe('count', Format(Co.Count()));
        Observer.Observe('other', Format(Ops.OtherCompany() <> ''));
        Observer.Finish();
    end;

    [Test]
    procedure S10_Other_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('CC:MODALL');
        Observer.Observe('1 set CC:MODALL', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Observer.Observe('4 sto', StoredOther());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S10_Other_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('CC:MODALL');
        Observer.Observe('2 set CC:MODALL', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Observer.Observe('5 sto', StoredOther());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S10_OtherIns_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('CC:INS');
        Observer.Observe('1 set CC:INS', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Observer.Observe('4 sto', StoredOther());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S10_OtherIns_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('CC:INS');
        Observer.Observe('2 set CC:INS', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Observer.Observe('5 sto', StoredOther());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S10_Same_NoRead()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('CC:SAME');
        Observer.Observe('1 set CC:SAME', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Observer.Observe('4 sto', StoredOther());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure S10_Same_Read()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(3, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Observer.Observe('1 rd', CurC(Host) + ' | ' + Lg());
        Host."Cmd".SetValue('CC:SAME');
        Observer.Observe('2 set CC:SAME', Lg());
        Observer.Observe('3 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('4 rows', RowsC(Host) + ' | ' + Lg());
        Observer.Observe('5 sto', StoredOther());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}
