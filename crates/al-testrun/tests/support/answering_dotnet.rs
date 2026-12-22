//! A .NET host for tests whose AL code makes calls the in-process stand-ins (al-host `inproc.rs`) do not serve: it
//! answers every one without a sidecar. Included by `#[path]` from the test files that use it.

/// A .NET host that answers every construction with a new handle, `ToString` with a text and every other call with the
/// StringBuilder it was called on.
struct Answering(u64);

impl al_host::dotnet::DotNetSession for Answering {
    fn construct(&mut self, ty: &al_host::dotnet::DotNetType, _: Vec<al_host::dotnet::DotNetArg>) -> Answer {
        self.0 += 1;
        Ok(al_host::dotnet::DotNetReply::value(
            al_host::dotnet::DotNetValue::Handle {
                handle: self.0,
                ty: ty.name.clone(),
            },
        ))
    }
    fn invoke(&mut self, t: al_host::dotnet::DotNetTarget, m: &str, _: Vec<al_host::dotnet::DotNetArg>) -> Answer {
        let value = match (t, m) {
            (_, "ToString") => al_host::dotnet::DotNetValue::Str("text".into()),
            (al_host::dotnet::DotNetTarget::Instance(handle), _) => al_host::dotnet::DotNetValue::Handle {
                handle,
                ty: "System.Text.StringBuilder".into(),
            },
            _ => al_host::dotnet::DotNetValue::Null,
        };
        Ok(al_host::dotnet::DotNetReply::value(value))
    }
    fn get_property(&mut self, _: al_host::dotnet::DotNetTarget, _: &str) -> Answer {
        Ok(al_host::dotnet::DotNetReply::value(al_host::dotnet::DotNetValue::Null))
    }
    fn set_property(&mut self, _: al_host::dotnet::DotNetTarget, _: &str, _: al_host::dotnet::DotNetValue) -> Answer {
        Ok(al_host::dotnet::DotNetReply::value(al_host::dotnet::DotNetValue::Null))
    }
    fn release(&mut self, _: &[al_host::dotnet::DotNetHandle]) {}
    fn close(self: Box<Self>) {}
}

type Answer = Result<al_host::dotnet::DotNetReply, al_host::dotnet::DotNetFailure>;

struct AnsweringHost;

impl al_host::dotnet::DotNetHost for AnsweringHost {
    fn availability(&self) -> Result<(), al_host::dotnet::DotNetUnavailable> {
        Ok(())
    }
    fn open_session(&self, _: &al_host::dotnet::DotNetSessionConfig) -> Box<dyn al_host::dotnet::DotNetSession> {
        Box::new(Answering(0))
    }
}

/// [`AnsweringHost`] behind the in-process stand-ins, as a run's .NET host.
pub fn with_stand_ins() -> std::sync::Arc<dyn al_host::dotnet::DotNetHost> {
    std::sync::Arc::new(al_host::inproc::InprocHost::new(std::sync::Arc::new(AnsweringHost)))
}
