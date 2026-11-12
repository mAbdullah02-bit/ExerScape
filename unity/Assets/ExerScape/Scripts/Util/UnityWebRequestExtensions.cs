using System.Threading.Tasks;
using UnityEngine.Networking;

namespace ExerScape.Util
{
    public static class UnityWebRequestExtensions
    {
        /// <summary>await-able SendWebRequest. Completes on the main thread.</summary>
        public static Task<UnityWebRequest> SendAsync(this UnityWebRequest request)
        {
            var tcs = new TaskCompletionSource<UnityWebRequest>();
            var op = request.SendWebRequest();
            op.completed += _ => tcs.TrySetResult(request);
            return tcs.Task;
        }

        /// <summary>True for "no internet / DNS / timeout" style failures.</summary>
        public static bool IsNetworkError(this UnityWebRequest r) =>
            r.result == UnityWebRequest.Result.ConnectionError;
    }
}
