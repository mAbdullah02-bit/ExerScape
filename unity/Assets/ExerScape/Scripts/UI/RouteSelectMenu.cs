using System;
using ExerScape.Data;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ExerScape.UI
{
    /// <summary>
    /// Builds one button per route from RouteCatalog (same ids as the app).
    /// Routes whose environment isn't built yet can be hidden with
    /// <see cref="availableRouteIds"/>.
    /// </summary>
    public class RouteSelectMenu : MonoBehaviour
    {
        public Transform buttonContainer;
        [Tooltip("Prefab with a Button and a TMP_Text child.")]
        public Button routeButtonPrefab;
        [Tooltip("Leave empty to show every route.")]
        public string[] availableRouteIds;
        public TMP_Text accountText;

        public event Action<VrRoute> RouteChosen;

        public void Show(string signedInAs)
        {
            gameObject.SetActive(true);
            if (accountText != null)
                accountText.text = string.IsNullOrEmpty(signedInAs)
                    ? "Not signed in: rides will sync after you sign in"
                    : "Signed in as " + signedInAs;

            foreach (Transform child in buttonContainer) Destroy(child.gameObject);
            foreach (var route in RouteCatalog.All)
            {
                if (availableRouteIds != null && availableRouteIds.Length > 0 &&
                    Array.IndexOf(availableRouteIds, route.id) < 0) continue;

                var button = Instantiate(routeButtonPrefab, buttonContainer);
                var label = button.GetComponentInChildren<TMP_Text>();
                if (label != null) label.text = route.name + "\n<size=70%>" + route.type + "</size>";
                var chosen = route;
                button.onClick.AddListener(() =>
                {
                    gameObject.SetActive(false);
                    RouteChosen?.Invoke(chosen);
                });
            }
        }
    }
}
