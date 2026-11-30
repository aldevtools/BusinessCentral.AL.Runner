codeunit 69200 "SI Trial Events"
{
    procedure Raise1()
    begin
        OnPhase1();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase1()
    begin
    end;

    procedure Raise2()
    begin
        OnPhase2();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase2()
    begin
    end;

    procedure Raise3()
    begin
        OnPhase3();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase3()
    begin
    end;

    procedure Raise4()
    begin
        OnPhase4();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase4()
    begin
    end;

    procedure Raise5()
    begin
        OnPhase5();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase5()
    begin
    end;

    procedure Raise6()
    begin
        OnPhase6();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase6()
    begin
    end;

    procedure Raise7()
    begin
        OnPhase7();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase7()
    begin
    end;

    procedure Raise8()
    begin
        OnPhase8();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase8()
    begin
    end;

    procedure Raise9()
    begin
        OnPhase9();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPhase9()
    begin
    end;

}

codeunit 69201 "SI Trial St1"
{
    SingleInstance = true;

    var
        N: Integer;
        Init: Boolean;
        V: Integer;

    procedure Peek(): Integer
    begin
        exit(N);
    end;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Memo(): Integer
    begin
        if not Init then begin
            Init := true;
            V := 5;
        end;
        exit(V);
    end;
}

codeunit 69202 "SI Trial St2"
{
    SingleInstance = true;

    var
        N: Integer;
        Init: Boolean;
        V: Integer;

    procedure Peek(): Integer
    begin
        exit(N);
    end;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Memo(): Integer
    begin
        if not Init then begin
            Init := true;
            V := 5;
        end;
        exit(V);
    end;
}

codeunit 69203 "SI Trial St3"
{
    SingleInstance = true;

    var
        N: Integer;
        Init: Boolean;
        V: Integer;

    procedure Peek(): Integer
    begin
        exit(N);
    end;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Memo(): Integer
    begin
        if not Init then begin
            Init := true;
            V := 5;
        end;
        exit(V);
    end;
}

codeunit 69204 "SI Trial St4"
{
    SingleInstance = true;

    var
        N: Integer;
        Init: Boolean;
        V: Integer;

    procedure Peek(): Integer
    begin
        exit(N);
    end;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Memo(): Integer
    begin
        if not Init then begin
            Init := true;
            V := 5;
        end;
        exit(V);
    end;
}

codeunit 69205 "SI Trial NS5"
{
    var
        N: Integer;

    procedure Touch()
    begin
        N += 1;
    end;
}

codeunit 69206 "SI Trial St6"
{
    SingleInstance = true;
    EventSubscriberInstance = Manual;

    var
        N: Integer;

    procedure BindMe()
    var
        Me: Codeunit "SI Trial St6";
    begin
        if BindSubscription(Me) then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase9', '', false, false)]
    local procedure OnPhase9()
    begin
        N += 1;
    end;
}

codeunit 69207 "SI Trial St7"
{
    SingleInstance = true;

    var
        N: Integer;
        Init: Boolean;
        V: Integer;

    procedure Peek(): Integer
    begin
        exit(N);
    end;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Memo(): Integer
    begin
        if not Init then begin
            Init := true;
            V := 5;
        end;
        exit(V);
    end;
}

table 69209 "SI Trial Setup"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69208 "SI Trial St8"
{
    SingleInstance = true;

    var
        Setup: Record "SI Trial Setup";

    procedure Peek(): Code[20]
    begin
        exit(Setup."Code");
    end;
}

codeunit 69210 "SI Trial St9"
{
    SingleInstance = true;

    var
        Inner: Codeunit "SI Trial St1";

    procedure Peek(): Integer
    begin
        exit(Inner.Peek());
    end;
}

table 69211 "SI Trial Shared"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Owner; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
