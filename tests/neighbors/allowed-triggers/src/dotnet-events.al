// `trigger Variable::Event(..)` names an event of a .NET variable, not a trigger of the codeunit.
dotnet
{
    assembly(System)
    {
        type(System.Timers.Timer; "NAT Timer") { }
    }
}

codeunit 78653 "NAT Event Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        [WithEvents]
        Timer: DotNet "NAT Timer";

    [Test]
    procedure EventTriggerOfADotNetVariable()
    begin
    end;

    trigger Timer::Elapsed(sender: Variant; e: DotNet "NAT Timer")
    begin
    end;
}
