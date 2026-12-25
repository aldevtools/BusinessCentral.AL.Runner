// Who hears the current row of a list page (`current_record_listener` in crates/al-vm/src/pages/open/landing.rs): nobody, the page's own
// OnAfterGetCurrRecord, a page extension's, a static subscriber's or a manual subscriber's. Each test is one cell that a BC 28.5
// container measured: the log of the open, of the moves, of Last and of Previous (a number = OnAfterGetRecord on that row,
// C = the page's OnAfterGetCurrRecord, XC = the extension's, SC = the subscriber's, MC = the manual subscriber's).

page 63500 "NB LL L Plain"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add(Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63501 "NB LL L Curr"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add(Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63502 "NB LL L Find"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add(Format(Rec.Id));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Held.Add('F(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Held.Add('N(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63503 "NB LL L Ext"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add(Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63505 "NB LL L Sub"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add(Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63513 "NB LL L Man"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add(Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

pageextension 63506 "NB LL L Ext Ext" extends "NB LL L Ext"
{
    trigger OnAfterGetCurrRecord()
    var
        Held: Codeunit "NB LL Held Log";
    begin
        Held.Add('XC' + Format(Rec.Id));
    end;
}

codeunit 63507 "NB LL L Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"NB LL L Sub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Hear(var Rec: Record "NB LL Row")
    var
        Held: Codeunit "NB LL Held Log";
    begin
        Held.Add('SC' + Format(Rec.Id));
    end;
}

codeunit 63508 "NB LL L Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"NB LL L Man", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Hear(var Rec: Record "NB LL Row")
    var
        Held: Codeunit "NB LL Held Log";
    begin
        Held.Add('MC' + Format(Rec.Id));
    end;
}

codeunit 63509 "NB LL Listeners"
{
    Subtype = Test;

    var
        Held: Codeunit "NB LL Held Log";

    [Test]
    procedure Ext_1R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(1);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[1;1;XC1;] last=Yes on 1 [] previous=No on 1 []');
    end;

    [Test]
    procedure Ext_2R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(2);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[1;2;1;1;XC1;] last=Yes on 2 [2;2;XC2;] previous=Yes on 1 [1;1;XC1;]');
    end;

    [Test]
    procedure Ext_5R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 5) + '1;1;XC1;] last=Yes on 5 [5;5;XC5;] previous=Yes on 4 [4;4;XC4;]');
    end;

    [Test]
    procedure Ext_20R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(20);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] last=Yes on 20 [20;20;XC20;] previous=Yes on 19 [19;19;XC19;]');
    end;

    [Test]
    procedure Ext_21R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(21);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] last=Yes on 21 [20;21;21;XC21;] previous=Yes on 20 [20;20;XC20;]');
    end;

    [Test]
    procedure Ext_25R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(25);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] last=Yes on 25 [' + Rows(20, 25) + '25;XC25;] previous=Yes on 24 [24;24;XC24;]');
    end;

    [Test]
    procedure Ext_45R_View()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_5R_Edit()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(5);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 5) + '1;1;XC1;] last=Yes on 5 [XC0;5;5;XC5;] previous=Yes on 4 [4;4;XC4;]');
    end;

    [Test]
    procedure Ext_45R_Edit()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] last=Yes on 45 [' + Rows(20, 45) + 'XC0;45;45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Sub_1R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(1);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[1;1;SC1;] last=Yes on 1 [] previous=No on 1 []');
    end;

    [Test]
    procedure Sub_2R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(2);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[1;2;1;1;SC1;] last=Yes on 2 [2;2;SC2;] previous=Yes on 1 [1;1;SC1;]');
    end;

    [Test]
    procedure Sub_5R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 5) + '1;1;SC1;] last=Yes on 5 [5;5;SC5;] previous=Yes on 4 [4;4;SC4;]');
    end;

    [Test]
    procedure Sub_20R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(20);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] last=Yes on 20 [20;20;SC20;] previous=Yes on 19 [19;19;SC19;]');
    end;

    [Test]
    procedure Sub_21R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(21);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] last=Yes on 21 [20;21;21;SC21;] previous=Yes on 20 [20;20;SC20;]');
    end;

    [Test]
    procedure Sub_25R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(25);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] last=Yes on 25 [' + Rows(20, 25) + '25;SC25;] previous=Yes on 24 [24;24;SC24;]');
    end;

    [Test]
    procedure Sub_45R_View()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_5R_Edit()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(5);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 5) + '1;1;SC1;] last=Yes on 5 [SC0;5;5;SC5;] previous=Yes on 4 [4;4;SC4;]');
    end;

    [Test]
    procedure Sub_45R_Edit()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] last=Yes on 45 [' + Rows(20, 45) + 'SC0;45;45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Plain_45R_N()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] last=Yes on 45 [2;' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_NN()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] Next=Yes [] last=Yes on 45 [3;' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_NP()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] Previous=Yes [] last=Yes on 45 [' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_NNP()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] Next=Yes [] Previous=Yes [] last=Yes on 45 [2;' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_F()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] First=Yes [] last=Yes on 45 [' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_G5()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(5)=' + Format(P.GoToKey(5)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] GoToKey(5)=Yes [] last=Yes on 45 [5;' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_G1()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(1)=' + Format(P.GoToKey(1)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] GoToKey(1)=Yes [] last=Yes on 45 [' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Curr_45R_N()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] Next=Yes [2;2;C2;] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45R_NN()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] Next=Yes [2;2;C2;] Next=Yes [3;3;C3;] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45R_NP()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] Next=Yes [2;2;C2;] Previous=Yes [1;1;C1;] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45R_NNP()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] Next=Yes [2;2;C2;] Next=Yes [3;3;C3;] Previous=Yes [2;2;C2;] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45R_F()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] First=Yes [] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45R_G5()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(5)=' + Format(P.GoToKey(5)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] GoToKey(5)=Yes [2;2;C2;3;3;C3;4;4;C4;5;5;C5;] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45R_G1()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(1)=' + Format(P.GoToKey(1)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] GoToKey(1)=Yes [] last=Yes on 45 [' + Rows(20, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Find_45R_N()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] Next=Yes [] last=Yes on 45 [2;20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45R_NN()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] Next=Yes [] Next=Yes [] last=Yes on 45 [3;20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45R_NP()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] Next=Yes [] Previous=Yes [] last=Yes on 45 [20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45R_NNP()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] Next=Yes [] Next=Yes [] Previous=Yes [] last=Yes on 45 [2;20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45R_F()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] First=Yes [] last=Yes on 45 [20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45R_G5()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(5)=' + Format(P.GoToKey(5)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] GoToKey(5)=Yes [] last=Yes on 45 [5;20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45R_G1()
    var
        P: TestPage "NB LL L Find";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(1)=' + Format(P.GoToKey(1)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] GoToKey(1)=Yes [] last=Yes on 45 [20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] previous=Yes on 44 []');
    end;

    [Test]
    procedure Ext_45R_N()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] Next=Yes [2;2;XC2;] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_45R_NN()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] Next=Yes [2;2;XC2;] Next=Yes [3;3;XC3;] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_45R_NP()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] Next=Yes [2;2;XC2;] Previous=Yes [1;1;XC1;] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_45R_NNP()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] Next=Yes [2;2;XC2;] Next=Yes [3;3;XC3;] Previous=Yes [2;2;XC2;] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_45R_F()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] First=Yes [] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_45R_G5()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(5)=' + Format(P.GoToKey(5)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] GoToKey(5)=Yes [2;2;XC2;3;3;XC3;4;4;XC4;5;5;XC5;] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Ext_45R_G1()
    var
        P: TestPage "NB LL L Ext";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(1)=' + Format(P.GoToKey(1)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] GoToKey(1)=Yes [] last=Yes on 45 [' + Rows(20, 45) + '45;XC45;] previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Sub_45R_N()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] Next=Yes [2;2;SC2;] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_45R_NN()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] Next=Yes [2;2;SC2;] Next=Yes [3;3;SC3;] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_45R_NP()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] Next=Yes [2;2;SC2;] Previous=Yes [1;1;SC1;] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_45R_NNP()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] Next=Yes [2;2;SC2;] Next=Yes [3;3;SC3;] Previous=Yes [2;2;SC2;] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_45R_F()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] First=Yes [] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_45R_G5()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(5)=' + Format(P.GoToKey(5)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] GoToKey(5)=Yes [2;2;SC2;3;3;SC3;4;4;SC4;5;5;SC5;] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Sub_45R_G1()
    var
        P: TestPage "NB LL L Sub";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(1)=' + Format(P.GoToKey(1)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] GoToKey(1)=Yes [] last=Yes on 45 [' + Rows(20, 45) + '45;SC45;] previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Plain_20R_NN()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(20);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] Next=Yes [] last=Yes on 20 [] previous=Yes on 19 []');
    end;

    [Test]
    procedure Plain_25R_NN()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(25);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] Next=Yes [] last=Yes on 25 [3;' + Rows(20, 25) + '] previous=Yes on 24 []');
    end;

    [Test]
    procedure Plain_45R_Edit_NN()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] Next=Yes [] Next=Yes [] last=Yes on 45 [3;' + Rows(20, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_G19()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(19)=' + Format(P.GoToKey(19)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] GoToKey(19)=Yes [] last=Yes on 45 [' + Rows(19, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_45R_G20()
    var
        P: TestPage "NB LL L Plain";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(20)=' + Format(P.GoToKey(20)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] GoToKey(20)=Yes [' + Rows(19, 40) + '] last=Yes on 45 [20;' + Rows(40, 45) + '] previous=Yes on 44 []');
    end;

    [Test]
    procedure Curr_45R_G20()
    var
        P: TestPage "NB LL L Curr";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' GoToKey(20)=' + Format(P.GoToKey(20)) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] GoToKey(20)=Yes [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;] last=Yes on 45 [' + Rows(40, 45) + '45;C45;] previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Man_45R_Unbound()
    var
        P: TestPage "NB LL L Man";
        S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;] Next=Yes [2;2;] Next=Yes [3;3;] last=Yes on 45 [' + Rows(20, 45) + '45;] previous=Yes on 44 [44;44;]');
    end;

    [Test]
    procedure Man_45R_Bound()
    var
        P: TestPage "NB LL L Man";
        Manual: Codeunit "NB LL L Manual";
        S: Text;
    begin
        Held.Fill(45);
        BindSubscription(Manual);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;MC1;] Next=Yes [2;2;MC2;] Next=Yes [3;3;MC3;] last=Yes on 45 [' + Rows(20, 45) + '45;MC45;] previous=Yes on 44 [44;44;MC44;]');
    end;

    local procedure Rows(First: Integer; Last: Integer) Result: Text
    var
        i: Integer;
    begin
        for i := First to Last do
            Result += Format(i) + ';';
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual %1, expected %2', Actual, Expected);
    end;
}
