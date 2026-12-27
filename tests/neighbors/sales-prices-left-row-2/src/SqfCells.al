// local object: probe shape of its own (an OnInit group 0 filter, by the rows it hides and by when it goes away)
table 50981 "NB SQF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Grp; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50982 "NB SQF Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Moment; Integer) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50981 "NB SQF Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Value: Text)
    begin
        if Entries = '' then
            Entries := Value
        else
            Entries += ';' + Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Seed(Moment: Integer; Hide: Text)
    var
        Row: Record "NB SQF Row";
        Cfg: Record "NB SQF Cfg";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 6 do begin
            Row."No." := I;
            Row.Tag := CopyStr(CopyStr('ABCDEF', I, 1), 1, 10);
            Row.Grp := 'S';
            if Row.Tag = Hide then
                Row.Grp := 'H';
            Row.Insert();
        end;
        Cfg.DeleteAll();
        Cfg.PK := '';
        Cfg.Moment := Moment;
        Cfg.Insert();
    end;
}

page 50981 "NB SQF List"
{
    PageType = List;
    SourceTable = "NB SQF Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(KClear; KClear)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp);
                    end;
                }
                field(Measured; Measured)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQF Log";
                    begin
                        Log.Add('M:start ' + Rec.Tag);
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Tag, Measured);
                        CurrPage.Update(false);
                        Log.Add('M:done ' + Rec.Tag);
                    end;
                }
            }
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        Rec.SetRange(Grp, 'S');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Cfg: Record "NB SQF Cfg";
        Log: Codeunit "NB SQF Log";
    begin
        if not Cleared and Cfg.Get('') then
            if Cfg.Moment = 1 then begin
                Cleared := true;
                Rec.SetRange(Grp);
            end;
        Log.Add('C:' + Rec.Tag);
    end;

    var
        Cleared: Boolean;
        KClear: Code[50];
        Measured: Code[50];
}

codeunit 50982 "NB SQF Init Filter Tests"
{
    Subtype = Test;

    [Test]
    procedure SQ_F_All_Curr_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, '', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Curr_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, '', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Curr_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, '', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Curr_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, '', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Curr_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, '', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Curr_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, '', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Ctl_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, '', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Ctl_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, '', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Ctl_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, '', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Ctl_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, '', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Ctl_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, '', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Ctl_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, '', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Stays_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, '', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Stays_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, '', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Stays_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, '', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Stays_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, '', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Stays_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, '', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_All_Stays_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, '', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Curr_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'F', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Curr_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'F', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Curr_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'F', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Curr_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'F', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Curr_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'F', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Curr_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'F', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Ctl_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'F', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Ctl_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'F', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Ctl_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'F', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Ctl_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'F', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Ctl_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'F', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Ctl_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'F', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Stays_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'F', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Stays_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'F', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Stays_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'F', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Stays_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'F', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Stays_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'F', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_After_Stays_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'F', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Curr_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'A', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Curr_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'A', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Curr_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'A', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Curr_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'A', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Curr_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'A', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Curr_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'A', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Ctl_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'A', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Ctl_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'A', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Ctl_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'A', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Ctl_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'A', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Ctl_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'A', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Ctl_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'A', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Stays_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'A', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Stays_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'A', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Stays_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'A', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Stays_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'A', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Stays_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'A', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_First_Stays_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'A', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Curr_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'C', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Curr_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'C', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Curr_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'C', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Curr_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'C', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Curr_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 'B', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Curr_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 'B', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Ctl_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'C', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Ctl_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'C', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Ctl_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'C', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Ctl_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'C', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Ctl_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 'B', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Ctl_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 'B', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Stays_One_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'C', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=true::C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Stays_One_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'C', 'C'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=C|next=false:C:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Stays_Range_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'C', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Stays_Range_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'C', 'C..D'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:C|cur=C|first=true:C:|rows=CD|next=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Stays_Not_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 'B', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_F_Target_Stays_Not_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 'B', '<>A'));
        Observer.Expect('cell', 'at=A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C');
        Observer.Verify();
    end;

    local procedure Cut(Full: Text): Text
    var
        Pos: Integer;
    begin
        Pos := StrPos(Full, 'M:start');
        if Pos = 0 then
            exit('noM ' + Full);
        exit(CopyStr(Full, Pos));
    end;

    local procedure Prep(var P: TestPage "NB SQF List"; ViewMode: Boolean; Moment: Integer; Hide: Text; Value: Text) Result: Text
    begin
        Log.Seed(Moment, Hide);
        Log.Take();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        if Moment = 2 then
            P.KClear.SetValue('V');
        Result := 'at=' + P.Tag.Value();
        P.Measured.SetValue(Value);
        Result += '|log=' + Cut(Log.Take()) + '|cur=' + P.Tag.Value();
    end;

    local procedure Cell(ViewMode: Boolean; Moment: Integer; Hide: Text; Value: Text) Result: Text
    var
        P: TestPage "NB SQF List";
        P2: TestPage "NB SQF List";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := Prep(P, ViewMode, Moment, Hide, Value);
        Moved := P.First();
        Result += '|first=' + Format(Moved, 0, 9) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();

        Prep(P2, ViewMode, Moment, Hide, Value);
        Moved := P2.Next();
        Result += '|next=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NB SQF Log";
}
