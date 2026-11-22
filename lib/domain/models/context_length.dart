/// The window a request is weighed against, in tokens, and whether the
/// server reported it (else it is the user's setting).
typedef ContextLength = ({int tokens, bool reported});

/// What a server says when asked the window it runs a model with: whether
/// it publishes windows at all, and the model's, once it has loaded it.
typedef ServerContextLength = ({bool published, int? tokens});

/// The windows servers reported: by base URL, then model id.
typedef ContextLengthsByServer = Map<String, Map<String, int>>;
