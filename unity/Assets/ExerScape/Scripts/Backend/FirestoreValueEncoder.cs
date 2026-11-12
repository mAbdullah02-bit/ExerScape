using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using Newtonsoft.Json.Linq;

namespace ExerScape.Backend
{
    /// <summary>
    /// Converts plain C# values to Firestore REST "Value" JSON.
    /// int/long -> integerValue, float/double -> doubleValue, DateTime ->
    /// timestampValue, IDictionary -> mapValue, IEnumerable -> arrayValue.
    /// Same rules as tool/src/firebase_rest.dart (verified against the live rules).
    /// </summary>
    public static class FirestoreValueEncoder
    {
        public static JObject EncodeFields(IDictionary<string, object> data)
        {
            var fields = new JObject();
            foreach (var kv in data) fields[kv.Key] = EncodeValue(kv.Value);
            return fields;
        }

        public static JObject EncodeValue(object v)
        {
            switch (v)
            {
                case null:
                    return new JObject { ["nullValue"] = JValue.CreateNull() };
                case bool b:
                    return new JObject { ["booleanValue"] = b };
                case int i:
                    return new JObject { ["integerValue"] = i.ToString(CultureInfo.InvariantCulture) };
                case long l:
                    return new JObject { ["integerValue"] = l.ToString(CultureInfo.InvariantCulture) };
                case float f:
                    return Double(f);
                case double d:
                    return Double(d);
                case string s:
                    return new JObject { ["stringValue"] = s };
                case DateTime dt:
                    return new JObject
                    {
                        ["timestampValue"] = dt.ToUniversalTime()
                            .ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture)
                    };
                case IDictionary<string, object> map:
                    return new JObject { ["mapValue"] = new JObject { ["fields"] = EncodeFields(map) } };
                case IEnumerable list:
                    var values = new JArray();
                    foreach (var item in list) values.Add(EncodeValue(item));
                    return new JObject { ["arrayValue"] = new JObject { ["values"] = values } };
                default:
                    throw new ArgumentException("Unsupported Firestore value type: " + v.GetType());
            }
        }

        static JObject Double(double d)
        {
            if (double.IsNaN(d) || double.IsInfinity(d)) d = 0;
            // float -> double widening adds noise (18.6f = 18.600000381); keep 4 dp.
            return new JObject { ["doubleValue"] = Math.Round(d, 4) };
        }
    }
}
