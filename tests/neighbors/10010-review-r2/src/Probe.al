table 50100 "ERC Tog"
{
    fields
    {
        field(1; Head; Code[20]) { }
        field(2; Line; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Flag; Boolean)
        {
            trigger OnValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'tab');
            end;
        }
        field(5; FlagOwn; Boolean)
        {
            trigger OnValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'tab');
            end;
        }
        field(6; Via; Boolean) { }
        field(7; Inner; Boolean)
        {
            trigger OnValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'via');
            end;
        }
    }
    keys { key(PK; Head, Line) { Clustered = true; } }

    procedure YN(B: Boolean): Text
    begin
        if B then
            exit('Y');
        exit('n');
    end;

    procedure Describe(): Text
    begin
        exit(Head + ',' + Format(Line) + ',' + Note + ',' + YN(Flag) + YN(FlagOwn) + YN(Via) + YN(Inner));
    end;
}

table 50101 "ERC Head"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50102 "ERC Db"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Note; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

tableextension 50100 "ERC Tog Ext" extends "ERC Tog"
{
    fields
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'teB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'teA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'teB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'teA');
            end;
        }
    }
}

codeunit 50101 "ERC Mode"
{
    SingleInstance = true;

    var
        Txt: Text;
        Raiser: Text;
        WriteKind: Text;

    procedure Setup(R: Text; W: Text)
    begin
        Raiser := R;
        WriteKind := W;
        Txt := '';
    end;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Take() R: Text
    begin
        R := Txt;
        Txt := '';
    end;

    procedure Hit(var Rec: Record "ERC Tog"; Tag: Text)
    begin
        if Tag <> Raiser then
            exit;
        Add(Tag);
        DoWrite(Rec);
        Error('');
    end;

    local procedure DoWrite(var Rec: Record "ERC Tog")
    var
        Other: Record "ERC Tog";
        Db: Record "ERC Db";
    begin
        case WriteKind of
            'ins':
                if Rec.Insert() then
                    Add('ins-ok')
                else
                    Add('ins-no');
            'mod':
                begin
                    Rec.Note := 'byMod';
                    if Rec.Modify() then
                        Add('mod-ok')
                    else
                        Add('mod-no');
                end;
            'del':
                if Rec.Delete() then
                    Add('del-ok')
                else
                    Add('del-no');
            'ren':
                if Rec.Rename(Rec.Head, Rec.Line + 100) then
                    Add('ren-ok')
                else
                    Add('ren-no');
            'oth':
                begin
                    Other.Get('H1', 20);
                    Other.Note := 'touched';
                    Other.Modify();
                    Other.Line := 90;
                    Other.Insert();
                end;
            'tbl', 'tblc':
                begin
                    Db."Code" := 'NEW';
                    Db.Insert();
                    Db.Get('S');
                    Db.Note := 'touched';
                    Db.Modify();
                    if WriteKind = 'tblc' then
                        Commit();
                end;
        end;
    end;
}

page 50201 "ERC Card"
{
    PageType = Card;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50202 "ERC Card Ext" extends "ERC Card"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50203 "ERC CardT"
{
    PageType = Card;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('new');
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('oninsert ' + Format(Rec.Line));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('onmodify ' + Format(Rec.Line));
        exit(true);
    end;

    trigger OnAfterGetRecord()
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('get ' + Format(Rec.Line));
    end;

    trigger OnAfterGetCurrRecord()
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('curr ' + Format(Rec.Line));
    end;
}

pageextension 50204 "ERC CardT Ext" extends "ERC CardT"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50205 "ERC CardD"
{
    PageType = Card;
    SourceTable = "ERC Tog";
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50206 "ERC CardD Ext" extends "ERC CardD"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50207 "ERC CardI"
{
    PageType = Card;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('oninsert ' + Format(Rec.Line));
        exit(true);
    end;
}

pageextension 50208 "ERC CardI Ext" extends "ERC CardI"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50209 "ERC CardK"
{
    PageType = Card;
    SourceTable = "ERC Tog";
    ApplicationArea = All;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50210 "ERC CardK Ext" extends "ERC CardK"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50211 "ERC CardN"
{
    PageType = Card;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('new');
    end;
}

pageextension 50212 "ERC CardN Ext" extends "ERC CardN"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50213 "ERC DLP"
{
    PageType = ListPart;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50214 "ERC HDLP"
{
    PageType = Document;
    SourceTable = "ERC Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "ERC DLP") { ApplicationArea = All; }
        }
    }
}

pageextension 50215 "ERC DLP Ext" extends "ERC DLP"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50216 "ERC Doc"
{
    PageType = Document;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50217 "ERC Doc Ext" extends "ERC Doc"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50218 "ERC LP"
{
    PageType = ListPart;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50219 "ERC HLP"
{
    PageType = Card;
    SourceTable = "ERC Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "ERC LP") { ApplicationArea = All; }
        }
    }
}

pageextension 50220 "ERC LP Ext" extends "ERC LP"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50221 "ERC LPL"
{
    PageType = ListPart;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50222 "ERC HLPL"
{
    PageType = Card;
    SourceTable = "ERC Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "ERC LPL") { ApplicationArea = All; SubPageLink = Head = field("Code"); }
        }
    }
}

pageextension 50223 "ERC LPL Ext" extends "ERC LPL"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50224 "ERC LPS"
{
    PageType = ListPart;
    SourceTable = "ERC Tog";
    ApplicationArea = All;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50225 "ERC HLPS"
{
    PageType = Card;
    SourceTable = "ERC Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "ERC LPS") { ApplicationArea = All; SubPageLink = Head = field("Code"); }
        }
    }
}

pageextension 50226 "ERC LPS Ext" extends "ERC LPS"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50227 "ERC List"
{
    PageType = List;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50228 "ERC List Ext" extends "ERC List"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50229 "ERC ListT"
{
    PageType = List;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('new');
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('oninsert ' + Format(Rec.Line));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('onmodify ' + Format(Rec.Line));
        exit(true);
    end;

    trigger OnAfterGetRecord()
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('get ' + Format(Rec.Line));
    end;

    trigger OnAfterGetCurrRecord()
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('curr ' + Format(Rec.Line));
    end;
}

pageextension 50230 "ERC ListT Ext" extends "ERC ListT"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50231 "ERC ListD"
{
    PageType = List;
    SourceTable = "ERC Tog";
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50232 "ERC ListD Ext" extends "ERC ListD"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50233 "ERC ListI"
{
    PageType = List;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('oninsert ' + Format(Rec.Line));
        exit(true);
    end;
}

pageextension 50234 "ERC ListI Ext" extends "ERC ListI"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50235 "ERC ListK"
{
    PageType = List;
    SourceTable = "ERC Tog";
    ApplicationArea = All;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50236 "ERC ListK Ext" extends "ERC ListK"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50237 "ERC ListN"
{
    PageType = List;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        M: Codeunit "ERC Mode";
    begin
        M.Add('new');
    end;
}

pageextension 50238 "ERC ListN Ext" extends "ERC ListN"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

page 50239 "ERC Wks"
{
    PageType = Worksheet;
    SourceTable = "ERC Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Head; Rec.Head) { ApplicationArea = All; }
                field(Line; Rec.Line) { ApplicationArea = All; }
                field(Flag; Rec.Flag) { ApplicationArea = All; }
                field(FlagOwn; Rec.FlagOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page');
                    end;
                }
                field(Via; Rec.Via)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        M: Codeunit "ERC Mode";
                    begin
                        M.Add('page before');
                        Rec.Validate(Inner, not Rec.Inner);
                        M.Add('page after');
                    end;
                }
                field(Inner; Rec.Inner) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50240 "ERC Wks Ext" extends "ERC Wks"
{
    layout
    {
        modify(Flag)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
        modify(FlagOwn)
        {
            trigger OnBeforeValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxB');
            end;

            trigger OnAfterValidate()
            var
                M: Codeunit "ERC Mode";
            begin
                M.Hit(Rec, 'pxA');
            end;
        }
    }
}

codeunit 50102 "ERC Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"ERC Card", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P1(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Card", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P2(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Card", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P3(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Card", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P4(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardT", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P5(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardT", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P6(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardT", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P7(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardT", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P8(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardD", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P9(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardD", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P10(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardD", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P11(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardD", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P12(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardI", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P13(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardI", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P14(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardI", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P15(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardI", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P16(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardK", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P17(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardK", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P18(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardK", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P19(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardK", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P20(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardN", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P21(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardN", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P22(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardN", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P23(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC CardN", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P24(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC DLP", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P25(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC DLP", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P26(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC DLP", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P27(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC DLP", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P28(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Doc", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P29(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Doc", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P30(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Doc", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P31(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Doc", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P32(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LP", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P33(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LP", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P34(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LP", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P35(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LP", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P36(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPL", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P37(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPL", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P38(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPL", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P39(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPL", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P40(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPS", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P41(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPS", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P42(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPS", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P43(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC LPS", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P44(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC List", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P45(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC List", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P46(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC List", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P47(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC List", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P48(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListT", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P49(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListT", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P50(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListT", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P51(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListT", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P52(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListD", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P53(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListD", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P54(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListD", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P55(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListD", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P56(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListI", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P57(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListI", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P58(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListI", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P59(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListI", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P60(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListK", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P61(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListK", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P62(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListK", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P63(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListK", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P64(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListN", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P65(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListN", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P66(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListN", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P67(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC ListN", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P68(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Wks", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure P69(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Wks", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure P70(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Wks", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure P71(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psB');
    end;

    [EventSubscriber(ObjectType::Page, Page::"ERC Wks", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure P72(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'psA');
    end;

    [EventSubscriber(ObjectType::Table, Database::"ERC Tog", 'OnBeforeValidateEvent', 'Flag', false, false)]
    local procedure T73(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'subB');
    end;

    [EventSubscriber(ObjectType::Table, Database::"ERC Tog", 'OnAfterValidateEvent', 'Flag', false, false)]
    local procedure T74(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'subA');
    end;

    [EventSubscriber(ObjectType::Table, Database::"ERC Tog", 'OnBeforeValidateEvent', 'FlagOwn', false, false)]
    local procedure T75(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'subB');
    end;

    [EventSubscriber(ObjectType::Table, Database::"ERC Tog", 'OnAfterValidateEvent', 'FlagOwn', false, false)]
    local procedure T76(var Rec: Record "ERC Tog")
    var
        M: Codeunit "ERC Mode";
    begin
        M.Hit(Rec, 'subA');
    end;
}

// First in the run: no refused test precedes these cells, so no earlier refusal flags them on main or head.
codeunit 50109 "ERC Tests Clean"
{
    Subtype = Test;

    var
        M: Codeunit "ERC Mode";
        R: Text;

    local procedure Seed()
    var
        Tog: Record "ERC Tog";
        Head: Record "ERC Head";
        Db: Record "ERC Db";
    begin
        Tog.DeleteAll();
        Head.DeleteAll();
        Db.DeleteAll();
        Tog.Head := 'H1';
        Tog.Line := 10;
        Tog.Flag := true;
        Tog.FlagOwn := true;
        Tog.Via := true;
        Tog.Inner := true;
        Tog.Insert();
        Tog.Line := 20;
        Tog.Insert();
        Head."Code" := 'H1';
        Head.Insert();
        Db."Code" := 'S';
        Db.Insert();
        Commit();
        ClearLastError();
        R := '';
    end;

    local procedure Rows() S: Text
    var
        Tog: Record "ERC Tog";
        D: Record "ERC Db";
    begin
        S := Format(Tog.Count()) + ':';
        if Tog.FindSet() then
            repeat
                S += '{' + Tog.Describe() + '}';
            until Tog.Next() = 0;
        S += ' x=';
        if D.FindSet() then
            repeat
                S += D."Code" + ':' + D.Note + ',';
            until D.Next() = 0;
    end;

    [TryFunction]
    local procedure Read_0(var TP: TestPage "ERC Card")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_2(var TP: TestPage "ERC CardD")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_3(var TP: TestPage "ERC CardI")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_4(var TP: TestPage "ERC CardK")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_5(var TP: TestPage "ERC CardN")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_1(var TP: TestPage "ERC CardT")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_6(var TP: TestPage "ERC HDLP")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_7(var TP: TestPage "ERC Doc")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_8(var TP: TestPage "ERC HLP")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_9(var TP: TestPage "ERC HLPL")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_10(var TP: TestPage "ERC HLPS")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_11(var TP: TestPage "ERC List")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_13(var TP: TestPage "ERC ListD")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_14(var TP: TestPage "ERC ListI")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_15(var TP: TestPage "ERC ListK")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_16(var TP: TestPage "ERC ListN")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_12(var TP: TestPage "ERC ListT")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_17(var TP: TestPage "ERC Wks")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [Test]
    procedure LP_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_none_OpenNew_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenNew();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_none_OpenNew_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenNew();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Wks_tab_Flag_none_OpenNew_Edit()
    var
        TP: TestPage "ERC Wks";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenNew();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_17(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_17(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LP_tab_Flag_none_OpenNew_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenNew();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_none_Stored_Trap()
    var
        TP: TestPage "ERC Card";
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        TP.Trap();
        Page.Run(Page::"ERC Card", Tog);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_none_New_Trap()
    var
        TP: TestPage "ERC Card";
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        TP.Trap();
        Page.Run(Page::"ERC Card", Tog);
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    [HandlerFunctions('H_Card_tab_Flag_none_Stored_Modal')]
    procedure Card_tab_Flag_none_Stored_Modal()
    var
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        Page.RunModal(Page::"ERC Card", Tog);
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [ModalPageHandler]
    procedure H_Card_tab_Flag_none_Stored_Modal(var TP: TestPage "ERC Card")
    begin
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('H_Card_tab_Flag_none_New_Modal')]
    procedure Card_tab_Flag_none_New_Modal()
    var
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        Page.RunModal(Page::"ERC Card", Tog);
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [ModalPageHandler]
    procedure H_Card_tab_Flag_none_New_Modal(var TP: TestPage "ERC Card")
    begin
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.OK().Invoke();
    end;

    [Test]
    procedure List_tab_Flag_none_Stored_Trap()
    var
        TP: TestPage "ERC List";
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        TP.Trap();
        Page.Run(Page::"ERC List", Tog);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_none_New_Trap()
    var
        TP: TestPage "ERC List";
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        TP.Trap();
        Page.Run(Page::"ERC List", Tog);
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    [HandlerFunctions('H_List_tab_Flag_none_Stored_Modal')]
    procedure List_tab_Flag_none_Stored_Modal()
    var
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        Page.RunModal(Page::"ERC List", Tog);
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [ModalPageHandler]
    procedure H_List_tab_Flag_none_Stored_Modal(var TP: TestPage "ERC List")
    begin
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('H_List_tab_Flag_none_New_Modal')]
    procedure List_tab_Flag_none_New_Modal()
    var
        Tog: Record "ERC Tog";
    begin
        Seed();
        M.Setup('tab', 'none');
        Tog.Get('H1', 10);
        Page.RunModal(Page::"ERC List", Tog);
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [ModalPageHandler]
    procedure H_List_tab_Flag_none_New_Modal(var TP: TestPage "ERC List")
    begin
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.OK().Invoke();
    end;

    [Test]
    procedure List_tab_Flag_none_Blank_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Last();
        R += 'next=' + Format(TP.Next()) + ' ';
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LPL_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC HLPL";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_9(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_9(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LPL_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC HLPL";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Lines.New();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_9(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_9(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardT_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC CardT";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardN_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC CardN";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_5(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_5(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardI_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC CardI";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_3(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_3(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardD_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC CardD";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_2(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_2(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardK_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC CardK";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_4(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_4(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardT_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC CardT";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardN_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC CardN";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_5(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_5(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardI_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC CardI";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_3(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_3(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardD_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC CardD";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_2(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_2(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardK_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC CardK";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_4(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_4(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardT_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC CardT";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardN_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC CardN";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_5(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_5(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardI_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC CardI";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_3(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_3(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardD_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC CardD";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_2(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_2(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardK_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC CardK";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_4(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_4(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListT_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC ListT";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListN_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC ListN";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_16(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_16(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListI_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC ListI";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_14(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_14(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListD_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC ListD";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_13(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_13(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListK_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC ListK";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_15(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_15(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListT_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC ListT";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListN_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC ListN";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_16(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_16(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListI_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC ListI";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_14(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_14(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListD_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC ListD";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_13(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_13(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListK_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC ListK";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_15(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_15(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListT_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC ListT";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListN_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC ListN";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_16(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_16(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListI_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC ListI";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_14(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_14(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListD_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC ListD";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_13(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_13(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListK_tab_Flag_none_NewKey_Edit()
    var
        TP: TestPage "ERC ListK";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.New();
        TP.Line.SetValue(50);
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_15(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_15(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LPS_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC HLPS";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_10(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_10(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LPS_tab_Flag_none_New_Edit()
    var
        TP: TestPage "ERC HLPS";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Lines.New();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_10(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_10(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_ins_Stored_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'ins');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_oth_Stored_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'oth');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_mod_Stored_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'mod');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_ins_Stored_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'ins');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_oth_Stored_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'oth');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_mod_Stored_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'mod');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LP_tab_Flag_ins_Stored_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'ins');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LP_tab_Flag_oth_Stored_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'oth');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LP_tab_Flag_mod_Stored_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'mod');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

}

codeunit 50110 "ERC Tests 0"
{
    Subtype = Test;

    var
        M: Codeunit "ERC Mode";
        R: Text;

    local procedure Seed()
    var
        Tog: Record "ERC Tog";
        Head: Record "ERC Head";
        Db: Record "ERC Db";
    begin
        Tog.DeleteAll();
        Head.DeleteAll();
        Db.DeleteAll();
        Tog.Head := 'H1';
        Tog.Line := 10;
        Tog.Flag := true;
        Tog.FlagOwn := true;
        Tog.Via := true;
        Tog.Inner := true;
        Tog.Insert();
        Tog.Line := 20;
        Tog.Insert();
        Head."Code" := 'H1';
        Head.Insert();
        Db."Code" := 'S';
        Db.Insert();
        Commit();
        ClearLastError();
        R := '';
    end;

    local procedure Rows() S: Text
    var
        Tog: Record "ERC Tog";
        D: Record "ERC Db";
    begin
        S := Format(Tog.Count()) + ':';
        if Tog.FindSet() then
            repeat
                S += '{' + Tog.Describe() + '}';
            until Tog.Next() = 0;
        S += ' x=';
        if D.FindSet() then
            repeat
                S += D."Code" + ':' + D.Note + ',';
            until D.Next() = 0;
    end;

    [TryFunction]
    local procedure Read_0(var TP: TestPage "ERC Card")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_2(var TP: TestPage "ERC CardD")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_3(var TP: TestPage "ERC CardI")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_4(var TP: TestPage "ERC CardK")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_5(var TP: TestPage "ERC CardN")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_1(var TP: TestPage "ERC CardT")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_6(var TP: TestPage "ERC HDLP")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_7(var TP: TestPage "ERC Doc")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_8(var TP: TestPage "ERC HLP")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_9(var TP: TestPage "ERC HLPL")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_10(var TP: TestPage "ERC HLPS")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Lines.Line.Value() + ' ' + 'Flag=' + TP.Lines.Flag.Value() + ' ' + 'FlagOwn=' + TP.Lines.FlagOwn.Value() + ' ' + 'Via=' + TP.Lines.Via.Value() + ' ' + 'Inner=' + TP.Lines.Inner.Value() + ' ' + 'Note=' + TP.Lines.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_11(var TP: TestPage "ERC List")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_13(var TP: TestPage "ERC ListD")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_14(var TP: TestPage "ERC ListI")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_15(var TP: TestPage "ERC ListK")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_16(var TP: TestPage "ERC ListN")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_12(var TP: TestPage "ERC ListT")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [TryFunction]
    local procedure Read_17(var TP: TestPage "ERC Wks")
    begin
        R += ' ctl=';
        R += 'Line=' + TP.Line.Value() + ' ' + 'Flag=' + TP.Flag.Value() + ' ' + 'FlagOwn=' + TP.FlagOwn.Value() + ' ' + 'Via=' + TP.Via.Value() + ' ' + 'Inner=' + TP.Inner.Value() + ' ' + 'Note=' + TP.Note.Value() + ' ';
    end;

    [Test]
    procedure Card_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Doc_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC Doc";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure DLP_tab_Flag_none_Stored_Edit()
    var
        TP: TestPage "ERC HDLP";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LPL_tab_Flag_none_OpenNew_Edit()
    var
        TP: TestPage "ERC HLPL";
    begin
        Seed();
        M.Setup('tab', 'none');
        TP.OpenNew();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(true);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_9(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_9(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure List_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC List";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_11(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Card_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC Card";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_0(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Doc_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC Doc";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Doc_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC Doc";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Doc_tab_Flag_ins_Stored_Edit()
    var
        TP: TestPage "ERC Doc";
    begin
        Seed();
        M.Setup('tab', 'ins');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Doc_tab_Flag_oth_Stored_Edit()
    var
        TP: TestPage "ERC Doc";
    begin
        Seed();
        M.Setup('tab', 'oth');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure Doc_tab_Flag_mod_Stored_Edit()
    var
        TP: TestPage "ERC Doc";
    begin
        Seed();
        M.Setup('tab', 'mod');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_7(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LP_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure LP_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC HLP";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_8(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure DLP_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC HDLP";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure DLP_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC HDLP";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure DLP_tab_Flag_ins_Stored_Edit()
    var
        TP: TestPage "ERC HDLP";
    begin
        Seed();
        M.Setup('tab', 'ins');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure DLP_tab_Flag_oth_Stored_Edit()
    var
        TP: TestPage "ERC HDLP";
    begin
        Seed();
        M.Setup('tab', 'oth');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure DLP_tab_Flag_mod_Stored_Edit()
    var
        TP: TestPage "ERC HDLP";
    begin
        Seed();
        M.Setup('tab', 'mod');
        TP.OpenEdit();
        TP.Lines.First();
        R += 'pre=' + M.Take();
        TP.Lines.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Lines.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_6(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardT_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC CardT";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure CardT_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC CardT";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_1(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListT_tab_Flag_ren_Stored_Edit()
    var
        TP: TestPage "ERC ListT";
    begin
        Seed();
        M.Setup('tab', 'ren');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;

    [Test]
    procedure ListT_tab_Flag_del_Stored_Edit()
    var
        TP: TestPage "ERC ListT";
    begin
        Seed();
        M.Setup('tab', 'del');
        TP.OpenEdit();
        TP.First();
        R += 'pre=' + M.Take();
        TP.Flag.SetValue(false);
        R += ' quiet log=' + M.Take();
        R += ' err=[' + GetLastErrorText() + ']';
        R += ' db=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog=' + M.Take();
        TP.Note.SetValue('n2');
        R += ' log2=' + M.Take();
        R += ' db2=' + Rows();
        if not Read_12(TP) then
            R += ' read failed: ' + GetLastErrorText();
        R += ' readlog2=' + M.Take();
        TP.Close();
        R += ' closed=' + Rows() + ' endlog=' + M.Take();
        Error('OBS %1', R);
    end;
}
