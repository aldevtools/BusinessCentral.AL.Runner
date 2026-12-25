// GoToKey onto and past the last row of a load of a long list, then Last, Next and Previous; and a find list page with no row
// trigger. Each test is one cell that a BC 28.5 container measured (corpus PR 2632, LastOnLongListBlocks.al). The pages are those of
// Listeners.al.

page 63514 "NB LL L FindNoRow"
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

codeunit 63515 "NB LL Blocks"
{
    Subtype = Test;

    var
        Held: Codeunit "NB LL Held Log";

    [Test]
    procedure Plain_45R_G19()
    var P: TestPage "NB LL L Plain"; S: Text;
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
    var P: TestPage "NB LL L Plain"; S: Text;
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
    var P: TestPage "NB LL L Curr"; S: Text;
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
    var P: TestPage "NB LL L Man"; S: Text;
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
    var P: TestPage "NB LL L Man"; S: Text; M: Codeunit "NB LL L Manual";
    begin
        BindSubscription(M);
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' [' + Held.Take() + ']';
        S += ' last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;MC1;] Next=Yes [2;2;MC2;] Next=Yes [3;3;MC3;] last=Yes on 45 [' + Rows(20, 45) + '45;MC45;] previous=Yes on 44 [44;44;MC44;]');
    end;

    [Test]
    procedure Plain_65V_G45_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(65);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G45=' + Format(P.GoToKey(45)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G45=Yes on 45 [' + Rows(19, 40) + Rows(39, 60) + '] Last=Yes on 65 [45;' + Rows(60, 65) + '] Previous=Yes on 64 []');
    end;

    [Test]
    procedure Plain_45V_G25_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G25=' + Format(P.GoToKey(25)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G25=Yes on 25 [' + Rows(19, 40) + '] Last=Yes on 45 [25;' + Rows(40, 45) + '] Previous=Yes on 44 []');
    end;

    [Test]
    procedure Plain_65V_G40_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(65);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G40=' + Format(P.GoToKey(40)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G40=Yes on 40 [' + Rows(19, 40) + Rows(39, 60) + '] Last=Yes on 65 [40;' + Rows(60, 65) + '] Previous=Yes on 64 []');
    end;

    [Test]
    procedure Plain_45V_G20_N_L()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [' + Rows(19, 40) + '] Next=Yes on 21 [] Last=Yes on 45 [21;' + Rows(40, 45) + ']');
    end;

    [Test]
    procedure Plain_45V_G20_P_L()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [' + Rows(19, 40) + '] Previous=Yes on 19 [] Last=Yes on 45 [19;' + Rows(40, 45) + ']');
    end;

    [Test]
    procedure Plain_40V_G20_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(40);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [' + Rows(19, 40) + '] Last=Yes on 40 [20;40;] Previous=Yes on 39 []');
    end;

    [Test]
    procedure Plain_21V_G20_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(21);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [19;20;21;] Last=Yes on 21 [] Previous=Yes on 20 []');
    end;

    [Test]
    procedure Plain_20V_G20_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(20);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [] Last=Yes on 20 [] Previous=Yes on 19 []');
    end;

    [Test]
    procedure Plain_30V_G20_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(30);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [' + Rows(19, 30) + '] Last=Yes on 30 [] Previous=Yes on 29 []');
    end;

    [Test]
    procedure Plain_30V_G20_N_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(30);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [' + Rows(19, 30) + '] Next=Yes on 21 [] Previous=Yes on 20 []');
    end;

    [Test]
    procedure Plain_45V_N19_L_P()
    var P: TestPage "NB LL L Plain"; S: Text; i: Integer;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        for i := 1 to 19 do P.Next();
        S += ' N19 on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] N19 on 20 [' + Rows(19, 40) + '] Last=Yes on 45 [20;' + Rows(40, 45) + '] Previous=Yes on 44 []');
    end;

    [Test]
    procedure Curr_65V_G40_L_P()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(65);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G40=' + Format(P.GoToKey(40)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G40=Yes on 40 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;21;21;C21;22;22;C22;23;23;C23;24;24;C24;25;25;C25;26;26;C26;27;27;C27;28;28;C28;29;29;C29;30;30;C30;31;31;C31;32;32;C32;33;33;C33;34;34;C34;35;35;C35;36;36;C36;37;37;C37;38;38;C38;39;39;C39;' + Rows(40, 60) + '40;40;C40;] Last=Yes on 65 [' + Rows(60, 65) + '65;C65;] Previous=Yes on 64 [64;64;C64;]');
    end;

    [Test]
    procedure Curr_45V_G20_P_L()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G20=Yes on 20 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;] Previous=Yes on 19 [19;19;C19;] Last=Yes on 45 [' + Rows(40, 45) + '45;C45;]');
    end;

    [Test]
    procedure Curr_40V_G20_L_P()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(40);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G20=Yes on 20 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;] Last=Yes on 40 [40;40;40;C40;] Previous=Yes on 39 [39;39;C39;]');
    end;

    [Test]
    procedure Curr_30V_G20_L_P()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(30);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G20=Yes on 20 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 30) + '20;20;C20;] Last=Yes on 30 [30;30;C30;] Previous=Yes on 29 [29;29;C29;]');
    end;

    [Test]
    procedure Curr_45V_G30_L_P()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G30=' + Format(P.GoToKey(30)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G30=Yes on 30 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;21;21;C21;22;22;C22;23;23;C23;24;24;C24;25;25;C25;26;26;C26;27;27;C27;28;28;C28;29;29;C29;30;30;C30;] Last=Yes on 45 [' + Rows(40, 45) + '45;C45;] Previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_45V_N19_L_P()
    var P: TestPage "NB LL L Curr"; S: Text; i: Integer;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        for i := 1 to 19 do P.Next();
        S += ' N19 on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] N19 on 20 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;] Last=Yes on 45 [' + Rows(40, 45) + '45;C45;] Previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Curr_65V_G45_L_P()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(65);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G45=' + Format(P.GoToKey(45)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G45=Yes on 45 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;21;21;C21;22;22;C22;23;23;C23;24;24;C24;25;25;C25;26;26;C26;27;27;C27;28;28;C28;29;29;C29;30;30;C30;31;31;C31;32;32;C32;33;33;C33;34;34;C34;35;35;C35;36;36;C36;37;37;C37;38;38;C38;39;39;C39;' + Rows(40, 60) + '40;40;C40;41;41;C41;42;42;C42;43;43;C43;44;44;C44;45;45;C45;] Last=Yes on 65 [' + Rows(60, 65) + '65;C65;] Previous=Yes on 64 [64;64;C64;]');
    end;

    [Test]
    procedure Sub_45V_G20_L_P()
    var P: TestPage "NB LL L Sub"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;SC1;] G20=Yes on 20 [2;2;SC2;3;3;SC3;4;4;SC4;5;5;SC5;6;6;SC6;7;7;SC7;8;8;SC8;9;9;SC9;10;10;SC10;11;11;SC11;12;12;SC12;13;13;SC13;14;14;SC14;15;15;SC15;16;16;SC16;17;17;SC17;18;18;SC18;19;19;SC19;' + Rows(20, 40) + '20;20;SC20;] Last=Yes on 45 [' + Rows(40, 45) + '45;SC45;] Previous=Yes on 44 [44;44;SC44;]');
    end;

    [Test]
    procedure Ext_45V_G20_L_P()
    var P: TestPage "NB LL L Ext"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;XC1;] G20=Yes on 20 [2;2;XC2;3;3;XC3;4;4;XC4;5;5;XC5;6;6;XC6;7;7;XC7;8;8;XC8;9;9;XC9;10;10;XC10;11;11;XC11;12;12;XC12;13;13;XC13;14;14;XC14;15;15;XC15;16;16;XC16;17;17;XC17;18;18;XC18;19;19;XC19;' + Rows(20, 40) + '20;20;XC20;] Last=Yes on 45 [' + Rows(40, 45) + '45;XC45;] Previous=Yes on 44 [44;44;XC44;]');
    end;

    [Test]
    procedure Man_45V_G20_L_P()
    var P: TestPage "NB LL L Man"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;] G20=Yes on 20 [2;2;3;3;4;4;5;5;6;6;7;7;8;8;9;9;10;10;11;11;12;12;13;13;14;14;15;15;16;16;17;17;18;18;19;' + Rows(19, 40) + '20;20;] Last=Yes on 45 [' + Rows(40, 45) + '45;] Previous=Yes on 44 [44;44;]');
    end;

    [Test]
    procedure Plain_45E_G20_L_P()
    var P: TestPage "NB LL L Plain"; S: Text;
    begin
        Held.Fill(45);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] G20=Yes on 20 [' + Rows(19, 40) + '] Last=Yes on 45 [20;' + Rows(40, 45) + '] Previous=Yes on 44 []');
    end;

    [Test]
    procedure Curr_45E_G20_L_P()
    var P: TestPage "NB LL L Curr"; S: Text;
    begin
        Held.Fill(45);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] G20=Yes on 20 [2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;] Last=Yes on 45 [' + Rows(40, 45) + 'C0;45;45;C45;] Previous=Yes on 44 [44;44;C44;]');
    end;

    [Test]
    procedure Find_45V_G20_L_P()
    var P: TestPage "NB LL L Find"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G20=' + Format(P.GoToKey(20)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] G20=Yes on 20 [19;20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;] Last=Yes on 45 [20;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] Previous=Yes on 44 []');
    end;

    [Test]
    procedure Find_45V_G5_L_P()
    var P: TestPage "NB LL L Find"; S: Text;
    begin
        Held.Fill(45);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G5=' + Format(P.GoToKey(5)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);1;N(1)=1;2;N(1)=1;3;N(1)=1;4;N(1)=1;5;N(1)=1;6;N(1)=1;7;N(1)=1;8;N(1)=1;9;N(1)=1;10;N(1)=1;11;N(1)=1;12;N(1)=1;13;N(1)=1;14;N(1)=1;15;N(1)=1;16;N(1)=1;17;N(1)=1;18;N(1)=1;19;N(1)=1;20;1;N(-1)=0;] G5=Yes on 5 [] Last=Yes on 45 [5;20;N(1)=1;21;N(1)=1;22;N(1)=1;23;N(1)=1;24;N(1)=1;25;N(1)=1;26;N(1)=1;27;N(1)=1;28;N(1)=1;29;N(1)=1;30;N(1)=1;31;N(1)=1;32;N(1)=1;33;N(1)=1;34;N(1)=1;35;N(1)=1;36;N(1)=1;37;N(1)=1;38;N(1)=1;39;N(1)=1;40;N(1)=1;41;N(1)=1;42;N(1)=1;43;N(1)=1;44;N(1)=1;45;N(1)=0;] Previous=Yes on 44 []');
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

// The cells of a find list page without a row trigger, in a codeunit of their own: a step that another codeunit's cells
// refuse on main does not flag these.
codeunit 63516 "NB LL NoRow Blocks"
{
    Subtype = Test;

    var
        Held: Codeunit "NB LL Held Log";

    [Test]
    procedure NoRow_3View_F_N_N_N()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(3);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] First=Yes on 1 [] Next=Yes on 2 [] Next=Yes on 3 [] Next=No on 3 []');
    end;

    [Test]
    procedure NoRow_5View_N_N_F_L_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] Next=Yes on 2 [] Next=Yes on 3 [] First=Yes on 1 [] Last=Yes on 5 [] Previous=Yes on 4 []');
    end;

    [Test]
    procedure NoRow_5View_L_N_P_F_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] Last=Yes on 5 [] Next=No on 5 [] Previous=Yes on 4 [] First=Yes on 1 [] Previous=No on 1 []');
    end;

    [Test]
    procedure NoRow_5View_G3_F_N_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G3=' + Format(P.GoToKey(3)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] G3=Yes on 3 [] First=Yes on 1 [] Next=Yes on 2 [] Previous=Yes on 1 []');
    end;

    [Test]
    procedure NoRow_5View_G3_L_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' G3=' + Format(P.GoToKey(3)) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] G3=Yes on 3 [] Last=Yes on 5 [] Previous=Yes on 4 []');
    end;

    [Test]
    procedure NoRow_1View_F_N_L_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(1);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=0;N(-1)=0;] First=Yes on 1 [] Next=No on 1 [] Last=Yes on 1 [] Previous=No on 1 []');
    end;

    [Test]
    procedure NoRow_5Edit_N_N_F_L_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(5);
        P.OpenEdit();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] Next=Yes on 2 [] Next=Yes on 3 [] First=Yes on 1 [] Last=Yes on 5 [] Previous=Yes on 4 []');
    end;

    [Test]
    procedure NoRow_25View_N_N_F_L_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(25);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' First=' + Format(P.First()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Last=' + Format(P.Last()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(-1)=0;] Next=Yes on 2 [] Next=Yes on 3 [] First=Yes on 1 [] Last=Yes on 25 [N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;] Previous=Yes on 24 []');
    end;

    [Test]
    procedure NoRow_5View_S_N_P()
    var P: TestPage "NB LL L FindNoRow"; S: Text;
    begin
        Held.Fill(5);
        P.OpenView();
        S := 'open[' + Held.Take() + ']';
        S += ' FindFirstField(r3)=' + Format(P.FindFirstField(Name, 'N3')) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Next=' + Format(P.Next()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        S += ' Previous=' + Format(P.Previous()) + ' on ' + P.Id.Value + ' [' + Held.Take() + ']';
        Check(S, 'open[F(=><);N(1)=1;N(1)=1;N(1)=1;N(1)=1;N(1)=0;N(-1)=0;] FindFirstField(r3)=Yes on 3 [] Next=Yes on 4 [] Previous=Yes on 3 []');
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
