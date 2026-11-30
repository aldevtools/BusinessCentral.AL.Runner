codeunit 69300 "SI Trial C Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase1', '', false, false)]
    local procedure OnPhase1()
    var
        St1: Codeunit "SI Trial St1";
    begin
        if St1.Peek() = 0 then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase2', '', false, false)]
    local procedure OnPhase2()
    var
        St2: Codeunit "SI Trial St2";
    begin
        St2.Touch();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase3', '', false, false)]
    local procedure OnPhase3()
    var
        St3: Codeunit "SI Trial St3";
    begin
        if St3.Memo() = 0 then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase4', '', false, false)]
    local procedure OnPhase4()
    var
        St4: Codeunit "SI Trial St4";
    begin
        if St4.Memo() = 0 then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase5', '', false, false)]
    local procedure OnPhase5()
    var
        NS5: Codeunit "SI Trial NS5";
    begin
        NS5.Touch();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase6', '', false, false)]
    local procedure OnPhase6()
    var
        St6: Codeunit "SI Trial St6";
    begin
        St6.BindMe();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase7', '', false, false)]
    local procedure OnPhase7()
    var
        St7: Codeunit "SI Trial St7";
    begin
        if St7.Peek() = 0 then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase8', '', false, false)]
    local procedure OnPhase8()
    var
        St8: Codeunit "SI Trial St8";
    begin
        if St8.Peek() = '' then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase9', '', false, false)]
    local procedure OnPhase9()
    var
        St9: Codeunit "SI Trial St9";
    begin
        if St9.Peek() = 0 then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase10', '', false, false)]
    local procedure OnPhase10()
    var
        St10: Codeunit "SI Trial St10";
    begin
        St10.Check();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SI Trial Events", 'OnPhase11', '', false, false)]
    local procedure OnPhase11()
    var
        St11: Codeunit "SI Trial St11";
    begin
        if St11.Draw() = 0 then;
    end;

}
