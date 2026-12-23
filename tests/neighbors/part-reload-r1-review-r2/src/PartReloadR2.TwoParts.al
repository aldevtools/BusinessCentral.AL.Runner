// Two-part host (assumption host-validate-two-parts-reload): the probe's validates ran a ModifyAll on a part's table and
// nothing else. Each cell writes P1's table another way; the ModifyAll cell is the control.
table 94960 "RT Head"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Write Kind"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "RT Line";
                Co: Record Company;
            begin
                case "Write Kind" of
                    'MODALL':
                        begin
                            Line.SetRange("Head No.", "No.");
                            Line.ModifyAll("Group Code", "Write Kind");
                        end;
                    'MODIFY':
                        begin
                            Line.Get("No.", 'B');
                            Line."Group Code" := "Write Kind";
                            Line.Modify();
                        end;
                    'INSERT':
                        begin
                            Line."Head No." := "No.";
                            Line.Book := 'F';
                            Line."Group Code" := "Write Kind";
                            Line.Insert();
                        end;
                    'DELOTHER':
                        begin
                            Line.Get("No.", 'F');
                            Line.Delete();
                        end;
                    'DELALL':
                        begin
                            Line.SetRange("Head No.", "No.");
                            Line.SetFilter(Book, 'F|G');
                            Line.DeleteAll();
                        end;
                    'COMPANY':
                        begin
                            Co.SetFilter(Name, '<>%1', CompanyName());
                            Co.FindFirst();
                            Line.ChangeCompany(Co.Name);
                            Line."Head No." := "No.";
                            Line.Book := 'F';
                            Line.Insert();
                        end;
                end;
            end;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 94961 "RT Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

table 94962 "RT Line B"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

page 94971 "RT Lines 1"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RT Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r1 ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c1 ' + Rec.Book);
    end;
}

page 94972 "RT Lines 2"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RT Line B";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r2 ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c2 ' + Rec.Book);
    end;
}

page 94973 "RT Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Write Kind"; Rec."Write Kind") { }
            }
            part(P1; "RT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "RT Lines 2")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

codeunit 94974 "RT Two Part Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Cell(Kind: Code[20]; Extra: Text)
    var
        Head: Record "RT Head";
        Line: Record "RT Line";
        LineB: Record "RT Line B";
        Host: TestPage "RT Card";
        Book: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        LineB.DeleteAll();
        Head."No." := 'H2';
        Head.Insert();
        foreach Book in 'B,D'.Split(',') do begin
            AddLine(CopyStr(Book, 1, 10));
            LineB."Head No." := 'H2';
            LineB.Book := CopyStr(Book, 1, 10);
            LineB."Group Code" := 'OLD';
            LineB.Insert();
        end;
        if Extra <> '' then
            foreach Book in Extra.Split(',') do
                AddLine(CopyStr(Book, 1, 10));
        Commit();
        Log.Reset();
        Host.OpenEdit();
        Log.Reset();
        Host."Write Kind".SetValue(Kind);
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value());
        Observer.Observe('read log', Log.Take());
        Host.Close();
        Observer.Verify();
    end;

    local procedure AddLine(Book: Code[10])
    var
        Line: Record "RT Line";
    begin
        Line."Head No." := 'H2';
        Line.Book := Book;
        Line."Group Code" := 'OLD';
        Line.Insert();
    end;

    [Test]
    procedure TwoParts_ModifyAll_Control()
    begin
        Cell('MODALL', '');
    end;

    [Test]
    procedure TwoParts_Modify_Standing()
    begin
        Cell('MODIFY', '');
    end;

    [Test]
    procedure TwoParts_Insert()
    begin
        Cell('INSERT', '');
    end;

    [Test]
    procedure TwoParts_Delete_Other_3to2()
    begin
        Cell('DELOTHER', 'F');
    end;

    [Test]
    procedure TwoParts_DeleteAll_Leaving2()
    begin
        Cell('DELALL', 'F,G');
    end;

    [Test]
    procedure TwoParts_Insert_OtherCompany()
    begin
        Cell('COMPANY', '');
    end;
}
