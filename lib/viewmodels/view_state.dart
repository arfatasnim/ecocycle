/// Common UI states for ViewModels across the application.
/// Represents the lifecycle of asynchronous networking and persistence operations:
/// - initial: Default state before any action is executed
/// - loading: Asynchronous operation is currently in progress
/// - success: Operation completed successfully and data is available
/// - error: Operation failed; errorMessage contains user-facing message
enum ViewState {
  initial,
  loading,
  success,
  error,
}

