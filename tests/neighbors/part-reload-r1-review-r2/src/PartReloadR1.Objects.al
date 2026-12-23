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
            'MODREFINS':
                begin
                    One.Get(Head."No.", CopyStr(Arg, 1, 10));
                    One."Group Code" := 'NEW';
                    One.Modify();
                    RefWrite(Head."No.", 'B99', true);
                end;
            'MODREFMOD':
                begin
                    One.Get(Head."No.", CopyStr(Arg, 1, 10));
                    One."Group Code" := 'NEW';
                    One.Modify();
                    RefWrite(Head."No.", 'B02', false);
                end;
            'RLMOD':
                begin
                    One.Get('H3', 'X01');
                    One."Group Code" := 'NEW';
                    One.Modify();
                    Head."Link No." := 'H3';
                end;
            'RLINS':
                begin
                    One.Init();
                    One."Head No." := 'H3';
                    One.Book := 'X99';
                    One.Insert();
                    Head."Link No." := 'H3';
                end;
            'RLDEL':
                begin
                    One.Get('H3', 'X01');
                    One.Delete();
                    Head."Link No." := 'H3';
                end;
            'RLDELALL':
                begin
                    Other.SetRange("Head No.", 'H3');
                    Other.DeleteAll();
                    Head."Link No." := 'H3';
                end;
            'CC':
                ChangeCo(Head."No.", Arg);
            else
                Error('RR Ops: unknown command %1', Cmd);
        end;
    end;

    local procedure RefWrite(HeadNo: Code[20]; Book: Code[10]; Ins: Boolean)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"RR Line");
        if not Ins then begin
            Ref.Field(1).SetRange(HeadNo);
            Ref.Field(2).SetRange(Book);
            Ref.FindFirst();
        end else begin
            Ref.Field(1).Value := HeadNo;
            Ref.Field(2).Value := Book;
        end;
        Ref.Field(3).Value := 'REF';
        if Ins then
            Ref.Insert()
        else
            Ref.Modify();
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

codeunit 94990 "RR Review R2"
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
    procedure H2_Del_Pos2()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host.Lines.GoToKey('H2', 'B02');
        Observer.Observe('pos', Lg());
        Host."Cmd".SetValue('DEL:B02');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H2_Del_Pos39()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host.Lines.GoToKey('H2', 'B39');
        Observer.Observe('pos', Lg());
        Host."Cmd".SetValue('DEL:B39');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H2_Del_Pos42()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host.Lines.GoToKey('H2', 'B42');
        Observer.Observe('pos', Lg());
        Host."Cmd".SetValue('DEL:B42');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H2_Del_Pos50()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host.Lines.GoToKey('H2', 'B50');
        Observer.Observe('pos', Lg());
        Host."Cmd".SetValue('DEL:B50');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H2_Del_Pos60()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(60, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host.Lines.GoToKey('H2', 'B60');
        Observer.Observe('pos', Lg());
        Host."Cmd".SetValue('DEL:B60');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H4_RLMOD()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RLMOD');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H4_RLINS()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RLINS');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H4_RLDEL()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RLDEL');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H4_RLDELALL()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('RLDELALL');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H5_ModRefIns()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODREFINS:B01');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;

    [Test]
    procedure H5_ModRefMod()
    var
        Host: TestPage "RR Card";
        B: Boolean;
    begin
        Initialize(5, false);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('open', Lg());
        Host."Cmd".SetValue('MODREFMOD:B01');
        Observer.Observe('1 set', Lg());
        Observer.Observe('2 rd', CurC(Host) + ' | ' + Lg());
        Observer.Observe('3 rows', RowsC(Host) + ' | ' + Lg());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Finish();
    end;
}
