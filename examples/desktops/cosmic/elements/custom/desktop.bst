# The desktop: COSMIC from RazorfinOS-org/cosmic-build-meta, with
# cosmic-greeter on greetd as the login screen.
kind: stack

depends:
  - cosmic.bst:core/public-stacks/cosmic-session.bst
  - cosmic.bst:core/public-stacks/cosmic-apps.bst
  - cosmic.bst:oci/integration/cosmic-greeter-config.bst
